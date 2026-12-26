package com.minar.app

import android.Manifest
import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import android.view.Surface
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import com.minar.app.notifications.PinnedNotificationHandler

class MainActivity : FlutterActivity(), SensorEventListener {
    companion object {
        private const val LOCATION_CHANNEL = "com.minar.app/location"
        private const val REQ_COARSE_LOCATION = 9101
        private const val NOTIFICATION_CHANNEL = "com.minar.app/pinned_notification"
        private const val QIBLA_CHANNEL = "com.minar.app/qibla_compass"
        private const val HEADING_ALPHA_NORMAL = 0.22f
        private const val HEADING_ALPHA_DAMPED = 0.11f
        private const val FALLBACK_VECTOR_ALPHA = 0.15f
        private const val DAMPED_DEADBAND_DEG = 1.0f
        private const val MAG_TRIGGER_MIN_UT = 20f
        private const val MAG_TRIGGER_MAX_UT = 75f
        private const val MAG_CLEAR_MIN_UT = 25f
        private const val MAG_CLEAR_MAX_UT = 68f
        private const val MAG_TRIGGER_HOLD_MS = 500L
        private const val MAG_CLEAR_HOLD_MS = 800L
        private const val FALLBACK_MIN_EMIT_INTERVAL_MS = 40L
    }

    private var pendingLocationResult: MethodChannel.Result? = null
    private var locationHandler: Handler? = null
    private var locationTimeoutRunnable: Runnable? = null
    private var locationCancellationSignal: CancellationSignal? = null
    private var locationListener: LocationListener? = null
    private var locationManagerRef: LocationManager? = null
    private var qiblaEventChannel: EventChannel? = null
    private var sensorManager: SensorManager? = null
    private var compassSink: EventChannel.EventSink? = null
    private var compassRegistered = false
    private var usingRotationVector = false
    private var magneticDeclination = 0f
    private var rotationAccuracy = -1
    private var magAccuracy = -1
    private var smoothedHeading: Float? = null
    private var latestFieldUt: Float? = null
    private var magneticInterference = false
    private var magTriggerStartMs: Long? = null
    private var magClearStartMs: Long? = null
    private var hasGravity = false
    private var hasMagnetic = false
    private var lastEmittedHeading: Float? = null
    private var lastEmittedTiltDeg = 0.0
    private var lastEmittedAccuracy = -1
    private var lastEmittedInterference = false
    private var lastFallbackEmitMs = 0L
    private val gravityValues = FloatArray(3)
    private val magneticValues = FloatArray(3)
    private val rotationMatrix = FloatArray(9)
    private val remappedMatrix = FloatArray(9)
    private val orientationAngles = FloatArray(3)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ScheduleRefreshScheduler.ensureScheduled(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "getCoarseLocation") {
                    if (pendingLocationResult != null) {
                        result.error("BUSY", "Location request already in progress.", null)
                        return@setMethodCallHandler
                    }
                    pendingLocationResult = result
                    handleCoarseLocationRequest()
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "mutedPrayerEpoch" -> result.success(PinnedNotificationHandler.mutedEpoch(this))
                    "getLocalTimeZone" -> {
                        result.success(java.util.TimeZone.getDefault().id)
                    }
                    "enableAndUpdate", "update" -> {
                        val arguments = call.arguments as? Map<*, *>
                        if (arguments == null) {
                            result.error("INVALID_ARGS", "Missing notification data", null)
                        } else {
                            try {
                                PinnedNotificationHandler.saveAndPost(
                                    this,
                                    JSONObject(arguments),
                                    call.method == "enableAndUpdate"
                                )
                                result.success(null)
                            } catch (error: Exception) {
                                result.error("NOTIFICATION_ERROR", error.message, null)
                            }
                        }
                    }
                    "disable" -> {
                        PinnedNotificationHandler.cancel(this)
                        result.success(null)
                    }
                    "isEnabled" -> result.success(PinnedNotificationHandler.isEnabled(this))
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.minar.app/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url != null) {
                            try {
                                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("ACTIVITY_FAILED", e.message, null)
                            }
                        } else {
                            result.error("INVALID_ARGS", "Missing url", null)
                        }
                    }
                    "getAppMetadata" -> {
                        val packageInfo = packageManager.getPackageInfo(packageName, 0)
                        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            packageInfo.longVersionCode.toInt()
                        } else {
                            @Suppress("DEPRECATION")
                            packageInfo.versionCode
                        }
                        val isPlay = BuildConfig.IS_PLAY_FLAVOR || isInstalledFromPlayStore()
                        val allowSelfUpdate = BuildConfig.ALLOW_SELF_UPDATE && !isPlay
                        result.success(mapOf(
                            "version" to packageInfo.versionName,
                            "build" to versionCode,
                            "isPlayStore" to isPlay,
                            "allowSelfUpdate" to allowSelfUpdate
                        ))
                    }
                    "getSystemHealth" -> {
                        val notificationsOk = NotificationManagerCompat.from(this).areNotificationsEnabled()
                        val exactAlarmsOk = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            (getSystemService(Context.ALARM_SERVICE) as? AlarmManager)
                                ?.canScheduleExactAlarms() ?: true
                        } else {
                            true
                        }
                        val batteryIgnored = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            (getSystemService(Context.POWER_SERVICE) as? PowerManager)
                                ?.isIgnoringBatteryOptimizations(packageName) ?: true
                        } else {
                            true
                        }
                        result.success(mapOf(
                            "notificationsEnabled" to notificationsOk,
                            "exactAlarmsAllowed" to exactAlarmsOk,
                            "batteryOptimizationIgnored" to batteryIgnored,
                            "backgroundRefreshScheduled" to ScheduleRefreshScheduler.isScheduled(this),
                            "lastBackgroundRefreshMs" to ScheduleRefreshScheduler.lastRefreshMs(this),
                            "sdkInt" to Build.VERSION.SDK_INT,
                            "androidRelease" to Build.VERSION.RELEASE,
                            "manufacturer" to Build.MANUFACTURER,
                            "model" to Build.MODEL,
                            "isPlayStore" to (BuildConfig.IS_PLAY_FLAVOR || isInstalledFromPlayStore())
                        ))
                    }
                    "openNotificationSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                }
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "openExactAlarmSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "openBatterySettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "scheduleBackgroundRefresh" -> {
                        ScheduleRefreshScheduler.ensureScheduled(this)
                        result.success(true)
                    }
                    "scheduleWidgetUpdates" -> {
                        val updateTimes = call.argument<List<Number>>("updateTimes")
                            ?.map { it.toLong() }
                            ?: emptyList()
                        WidgetUpdateScheduler.schedule(this, updateTimes)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.minar.app/updater")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCacheDir" -> {
                        result.success(cacheDir.absolutePath)
                    }
                    "canRequestPackageInstalls" -> {
                        if (!BuildConfig.ALLOW_SELF_UPDATE) {
                            result.success(false)
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            result.success(packageManager.canRequestPackageInstalls())
                        } else {
                            result.success(true)
                        }
                    }
                    "openInstallPermissionSettings" -> {
                        if (!BuildConfig.ALLOW_SELF_UPDATE) {
                            result.success(false)
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            try {
                                val intent = Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("SETTINGS_ERROR", e.message, null)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "installApk" -> {
                        if (!BuildConfig.ALLOW_SELF_UPDATE) {
                            result.error("SELF_UPDATE_DISABLED", "Self-APK install is disabled in Play builds", null)
                        } else {
                            val filePath = call.argument<String>("filePath")
                            val version = call.argument<String>("version")
                            if (filePath != null && version != null) {
                                installApk(filePath, version, result)
                            } else {
                                result.error("INVALID_ARGS", "Missing filePath or version", null)
                            }
                        }
                    }
                    "validateApk" -> {
                        if (!BuildConfig.ALLOW_SELF_UPDATE) {
                            result.success(false)
                        } else {
                            val filePath = call.argument<String>("filePath")
                            val version = call.argument<String>("version")
                            result.success(filePath != null && version != null && isValidUpdate(filePath, version))
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        qiblaEventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, QIBLA_CHANNEL).also {
            it.setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    compassSink = events
                    val args = arguments as? Map<*, *>
                    val lat = (args?.get("latitude") as? Number)?.toDouble()
                    val lon = (args?.get("longitude") as? Number)?.toDouble()
                    magneticDeclination = if (
                        lat != null && lon != null &&
                        lat.isFinite() && lon.isFinite() &&
                        lat in -90.0..90.0 && lon in -180.0..180.0
                    ) {
                        GeomagneticField(
                            lat.toFloat(),
                            lon.toFloat(),
                            0f,
                            System.currentTimeMillis()
                        ).declination
                    } else {
                        0f
                    }
                    resetCompassState()
                    registerCompassListeners()
                }

                override fun onCancel(arguments: Any?) {
                    unregisterCompassListeners()
                    compassSink = null
                    resetCompassState()
                }
            })
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        unregisterCompassListeners()
        qiblaEventChannel?.setStreamHandler(null)
        qiblaEventChannel = null
        compassSink = null
        cancelPendingLocationRequest()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onPause() {
        magTriggerStartMs = null
        magClearStartMs = null
        unregisterCompassListeners()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        magTriggerStartMs = null
        magClearStartMs = null
        if (compassSink != null) {
            registerCompassListeners()
        }
    }

    override fun onDestroy() {
        unregisterCompassListeners()
        qiblaEventChannel?.setStreamHandler(null)
        qiblaEventChannel = null
        compassSink = null
        cancelPendingLocationRequest()
        super.onDestroy()
    }

    private fun cancelPendingLocationRequest() {
        locationTimeoutRunnable?.let { runnable ->
            locationHandler?.removeCallbacks(runnable)
        }
        locationTimeoutRunnable = null
        locationHandler = null
        locationCancellationSignal?.cancel()
        locationCancellationSignal = null
        locationListener?.let { listener ->
            try {
                locationManagerRef?.removeUpdates(listener)
            } catch (_: Exception) {}
        }
        locationListener = null
        locationManagerRef = null
        pendingLocationResult = null
    }

    private fun resetCompassState() {
        smoothedHeading = null
        rotationAccuracy = -1
        magAccuracy = -1
        latestFieldUt = null
        magneticInterference = false
        magTriggerStartMs = null
        magClearStartMs = null
        lastTiltDeg = 0.0
        hasGravity = false
        hasMagnetic = false
        lastEmittedHeading = null
        lastEmittedTiltDeg = 0.0
        lastEmittedAccuracy = -1
        lastEmittedInterference = false
        lastFallbackEmitMs = 0L
    }

    private fun effectiveCompassAccuracy(): Int {
        // Prefer magnetometer accuracy when available (more reliable on Samsung devices).
        return if (magAccuracy != -1) magAccuracy else rotationAccuracy
    }

    private fun updateMagneticState(x: Float, y: Float, z: Float) {
        val magnitude = kotlin.math.sqrt((x * x + y * y + z * z).toDouble()).toFloat()
        if (!magnitude.isFinite()) return
        latestFieldUt = magnitude
        val nowMs = SystemClock.elapsedRealtime()
        if (!magneticInterference) {
            if (magnitude < MAG_TRIGGER_MIN_UT || magnitude > MAG_TRIGGER_MAX_UT) {
                val start = magTriggerStartMs ?: nowMs.also { magTriggerStartMs = it }
                if (nowMs - start >= MAG_TRIGGER_HOLD_MS) {
                    magneticInterference = true
                    magTriggerStartMs = null
                    magClearStartMs = null
                }
            } else {
                magTriggerStartMs = null
            }
        } else {
            if (magnitude in MAG_CLEAR_MIN_UT..MAG_CLEAR_MAX_UT) {
                val start = magClearStartMs ?: nowMs.also { magClearStartMs = it }
                if (nowMs - start >= MAG_CLEAR_HOLD_MS) {
                    magneticInterference = false
                    magClearStartMs = null
                    magTriggerStartMs = null
                }
            } else {
                magClearStartMs = null
            }
        }
    }

    private fun registerCompassListeners() {
        if (compassRegistered) return
        val manager = sensorManager ?: (getSystemService(Context.SENSOR_SERVICE) as? SensorManager).also {
            sensorManager = it
        }
        if (manager == null) {
            compassSink?.success(mapOf("available" to false, "accuracy" to -1))
            return
        }

        val rotationVector = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val mag = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (rotationVector != null) {
            usingRotationVector = true
            val rvOk = manager.registerListener(this, rotationVector, SensorManager.SENSOR_DELAY_UI)
            // Always monitor TYPE_MAGNETIC_FIELD alongside TYPE_ROTATION_VECTOR for µT magnitude and accuracy.
            if (mag != null) {
                manager.registerListener(this, mag, SensorManager.SENSOR_DELAY_NORMAL)
            }
            compassRegistered = rvOk
            if (!compassRegistered) {
                try { manager.unregisterListener(this) } catch (_: Exception) {}
                compassSink?.success(mapOf("available" to false, "accuracy" to -1))
            }
            return
        }

        val accel = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (accel != null && mag != null) {
            usingRotationVector = false
            val aOk = manager.registerListener(this, accel, SensorManager.SENSOR_DELAY_UI)
            val mOk = manager.registerListener(this, mag, SensorManager.SENSOR_DELAY_UI)
            compassRegistered = aOk && mOk
            if (!compassRegistered) {
                try { manager.unregisterListener(this) } catch (_: Exception) {}
                compassSink?.success(mapOf("available" to false, "accuracy" to -1))
            }
            return
        }

        compassSink?.success(mapOf("available" to false, "accuracy" to -1))
    }

    private fun unregisterCompassListeners() {
        if (!compassRegistered) return
        try {
            sensorManager?.unregisterListener(this)
        } catch (_: Exception) {}
        compassRegistered = false
    }

    private fun smoothVector(dst: FloatArray, src: FloatArray, seeded: Boolean) {
        if (!seeded) {
            System.arraycopy(src, 0, dst, 0, 3)
            return
        }
        for (i in 0..2) {
            dst[i] = dst[i] + (src[i] - dst[i]) * FALLBACK_VECTOR_ALPHA
        }
    }

    private fun emitCompassReading(
        sink: EventChannel.EventSink,
        heading: Float,
        tiltDeg: Double,
    ) {
        val accuracy = effectiveCompassAccuracy()
        if (!shouldEmitCompassReading(
                lastHeading = lastEmittedHeading,
                nextHeading = heading,
                lastTiltDeg = lastEmittedTiltDeg,
                nextTiltDeg = tiltDeg,
                lastAccuracy = lastEmittedAccuracy,
                nextAccuracy = accuracy,
                lastInterference = lastEmittedInterference,
                nextInterference = magneticInterference,
            )
        ) {
            return
        }
        lastEmittedHeading = heading
        lastEmittedTiltDeg = tiltDeg
        lastEmittedAccuracy = accuracy
        lastEmittedInterference = magneticInterference
        sink.success(
            mapOf(
                "available" to true,
                "heading" to heading.toDouble(),
                "accuracy" to accuracy,
                "tiltDeg" to tiltDeg,
                "fieldUt" to latestFieldUt?.toDouble(),
                "magneticInterference" to magneticInterference
            )
        )
    }

    private var lastTiltDeg = 0.0

    override fun onSensorChanged(event: SensorEvent) {
        val sink = compassSink ?: return
        if (event.values.size < 3) return
        if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            updateMagneticState(event.values[0], event.values[1], event.values[2])
            if (magAccuracy == -1 && event.accuracy >= 0) {
                magAccuracy = event.accuracy
            }
            if (usingRotationVector) {
                return
            }
        }

        val matrixReady = when {
            usingRotationVector && event.sensor.type == Sensor.TYPE_ROTATION_VECTOR -> {
                if (rotationAccuracy == -1 && event.accuracy >= 0) {
                    rotationAccuracy = event.accuracy
                }
                SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                true
            }
            !usingRotationVector && event.sensor.type == Sensor.TYPE_ACCELEROMETER -> {
                smoothVector(gravityValues, event.values, hasGravity)
                hasGravity = true
                if (!hasMagnetic) {
                    false
                } else {
                    val nowMs = SystemClock.elapsedRealtime()
                    if (nowMs - lastFallbackEmitMs < FALLBACK_MIN_EMIT_INTERVAL_MS) {
                        false
                    } else {
                        val ready = SensorManager.getRotationMatrix(rotationMatrix, null, gravityValues, magneticValues)
                        if (ready) {
                            lastFallbackEmitMs = nowMs
                        }
                        ready
                    }
                }
            }
            !usingRotationVector && event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD -> {
                smoothVector(magneticValues, event.values, hasMagnetic)
                hasMagnetic = true
                false
            }
            else -> false
        }

        if (!matrixReady) return

        // Compute total tilt from horizontal plane using device Z-axis alignment with world vertical (R[2][2]).
        val cosTilt = kotlin.math.abs(rotationMatrix[8].toDouble()).coerceIn(0.0, 1.0)
        val tiltDeg = Math.toDegrees(kotlin.math.acos(cosTilt))
        lastTiltDeg = tiltDeg

        val rotation = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display?.rotation ?: Surface.ROTATION_0
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.rotation
        }

        val matrix = when (rotation) {
            Surface.ROTATION_90 -> {
                SensorManager.remapCoordinateSystem(rotationMatrix, SensorManager.AXIS_Y, SensorManager.AXIS_MINUS_X, remappedMatrix)
                remappedMatrix
            }
            Surface.ROTATION_180 -> {
                SensorManager.remapCoordinateSystem(rotationMatrix, SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y, remappedMatrix)
                remappedMatrix
            }
            Surface.ROTATION_270 -> {
                SensorManager.remapCoordinateSystem(rotationMatrix, SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_X, remappedMatrix)
                remappedMatrix
            }
            else -> rotationMatrix
        }

        SensorManager.getOrientation(matrix, orientationAngles)
        val magneticHeading = ((Math.toDegrees(orientationAngles[0].toDouble()).toFloat()) + 360f) % 360f
        val trueHeading = (magneticHeading + magneticDeclination + 360f) % 360f

        val accuracy = effectiveCompassAccuracy()
        val dampedMode = !usingRotationVector || accuracy in 0..1 || magneticInterference
        val alpha = if (dampedMode) HEADING_ALPHA_DAMPED else HEADING_ALPHA_NORMAL

        val prev = smoothedHeading
        val next = if (prev == null) {
            trueHeading
        } else {
            val delta = ((trueHeading - prev + 540f) % 360f) - 180f
            if (dampedMode && kotlin.math.abs(delta) < DAMPED_DEADBAND_DEG) {
                prev
            } else {
                (prev + delta * alpha + 360f) % 360f
            }
        }
        smoothedHeading = next

        emitCompassReading(sink, next, tiltDeg)
    }

    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {
        when (sensor.type) {
            Sensor.TYPE_MAGNETIC_FIELD -> magAccuracy = accuracy
            Sensor.TYPE_ROTATION_VECTOR -> rotationAccuracy = accuracy
            else -> return
        }
        val heading = smoothedHeading ?: return
        val sink = compassSink ?: return
        emitCompassReading(sink, heading, lastTiltDeg)
    }

    private fun isInstalledFromPlayStore(): Boolean {
        return try {
            val installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                packageManager.getInstallSourceInfo(packageName).installingPackageName
            } else {
                @Suppress("DEPRECATION")
                packageManager.getInstallerPackageName(packageName)
            }
            installer == "com.android.vending"
        } catch (_: Exception) {
            false
        }
    }

    @Suppress("DEPRECATION")
    private fun isValidUpdate(filePath: String, version: String): Boolean {
        return try {
            val file = java.io.File(filePath).canonicalFile
            val updatesDir = java.io.File(cacheDir, "updates").canonicalFile
            if (file.parentFile != updatesDir || !file.isFile) return false
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
            val archive = packageManager.getPackageArchiveInfo(file.path, flags) ?: return false
            val installed = packageManager.getPackageInfo(packageName, flags)
            if (archive.packageName != packageName || archive.versionName != version) return false
            val archiveCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) archive.longVersionCode else archive.versionCode.toLong()
            val installedCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) installed.longVersionCode else installed.versionCode.toLong()
            if (archiveCode <= installedCode) return false
            val archiveSigners = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) archive.signingInfo?.apkContentsSigners else archive.signatures
            val installedSigners = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) installed.signingInfo?.apkContentsSigners else installed.signatures
            archiveSigners != null && installedSigners != null && archiveSigners.isNotEmpty() &&
                archiveSigners.size == installedSigners.size && archiveSigners.toSet() == installedSigners.toSet()
        } catch (_: Exception) {
            false
        }
    }

    private fun installApk(filePath: String, version: String, result: MethodChannel.Result) {
        try {
            val file = java.io.File(filePath)
            if (!file.exists()) {
                result.error("FILE_NOT_FOUND", "APK file does not exist", null)
                return
            }
            if (!isValidUpdate(filePath, version)) {
                result.error("INVALID_APK", "APK package, version, or signature does not match the installed app", null)
                return
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (!packageManager.canRequestPackageInstalls()) {
                    val intent = Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                        data = Uri.parse("package:$packageName")
                    }
                    startActivity(intent)
                    result.success(false)
                    return
                }
            }

            val contentUri = androidx.core.content.FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION
                clipData = android.content.ClipData.newRawUri("Minar update", contentUri)
            }
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("INSTALL_ERROR", e.message, null)
        }
    }

    private fun handleCoarseLocationRequest() {
        val hasPermission = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        if (!hasPermission) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION),
                REQ_COARSE_LOCATION
            )
            return
        }

        fetchBatterySaverCoarseFix()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_COARSE_LOCATION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                fetchBatterySaverCoarseFix()
            } else {
                finishLocationError(
                    "PERMISSION_DENIED",
                    "Location access was denied. Enable it in Android settings or use IP mode."
                )
            }
        }
    }

    @Suppress("MissingPermission")
    private fun fetchBatterySaverCoarseFix() {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (lm == null) {
            finishLocationError("UNAVAILABLE", "Location service unavailable.")
            return
        }

        val networkEnabled = lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        val passiveEnabled = lm.isProviderEnabled(LocationManager.PASSIVE_PROVIDER)
        if (!networkEnabled && !passiveEnabled) {
            finishLocationError(
                "LOCATION_OFF",
                "Device location is turned off. Turn on Location or switch to Network IP mode."
            )
            return
        }

        val twentyMinutesMs = 20 * 60 * 1000L
        val now = System.currentTimeMillis()
        val cached = lm.getLastKnownLocation(LocationManager.NETWORK_PROVIDER)
            ?: lm.getLastKnownLocation(LocationManager.PASSIVE_PROVIDER)

        if (cached != null && (now - cached.time) < twentyMinutesMs) {
            finishLocationSuccess(cached)
            return
        }

        val provider = if (networkEnabled) {
            LocationManager.NETWORK_PROVIDER
        } else {
            LocationManager.PASSIVE_PROVIDER
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val cancelSignal = CancellationSignal()
            val handler = Handler(Looper.getMainLooper())
            val timeoutRunnable = Runnable {
                cancelSignal.cancel()
                if (cached != null) {
                    finishLocationSuccess(cached)
                } else {
                    finishLocationError(
                        "TIMEOUT",
                        "Could not get coarse location quickly. Try Network IP mode."
                    )
                }
            }
            locationCancellationSignal = cancelSignal
            locationHandler = handler
            locationTimeoutRunnable = timeoutRunnable
            locationManagerRef = lm
            handler.postDelayed(timeoutRunnable, 8000L)

            try {
                lm.getCurrentLocation(
                    provider,
                    cancelSignal,
                    mainExecutor
                ) { location ->
                    handler.removeCallbacks(timeoutRunnable)
                    if (location != null) {
                        finishLocationSuccess(location)
                    } else if (cached != null) {
                        finishLocationSuccess(cached)
                    } else {
                        finishLocationError(
                            "NO_FIX",
                            "Could not determine coarse location. Use Network IP mode or pick a city."
                        )
                    }
                }
            } catch (e: Exception) {
                handler.removeCallbacks(timeoutRunnable)
                if (cached != null) {
                    finishLocationSuccess(cached)
                } else {
                    finishLocationError("ERROR", "Unable to read coarse location.")
                }
            }
        } else {
            val handler = Handler(Looper.getMainLooper())
            var listenerRef: LocationListener? = null
            val timeoutRunnable = Runnable {
                listenerRef?.let {
                    try { lm.removeUpdates(it) } catch (_: Exception) {}
                }
                if (cached != null) {
                    finishLocationSuccess(cached)
                } else {
                    finishLocationError(
                        "TIMEOUT",
                        "Could not get coarse location quickly. Try Network IP mode."
                    )
                }
            }
            val listener = object : LocationListener {
                override fun onLocationChanged(location: Location) {
                    handler.removeCallbacks(timeoutRunnable)
                    try { lm.removeUpdates(this) } catch (_: Exception) {}
                    finishLocationSuccess(location)
                }
                @Deprecated("Deprecated in Java")
                override fun onStatusChanged(p: String?, status: Int, extras: Bundle?) {}
                override fun onProviderEnabled(p: String) {}
                override fun onProviderDisabled(p: String) {}
            }
            listenerRef = listener
            locationListener = listener
            locationHandler = handler
            locationTimeoutRunnable = timeoutRunnable
            locationManagerRef = lm
            handler.postDelayed(timeoutRunnable, 8000L)
            try {
                @Suppress("DEPRECATION")
                lm.requestSingleUpdate(provider, listener, Looper.getMainLooper())
            } catch (e: Exception) {
                handler.removeCallbacks(timeoutRunnable)
                if (cached != null) {
                    finishLocationSuccess(cached)
                } else {
                    finishLocationError("ERROR", "Unable to read coarse location.")
                }
            }
        }
    }

    private fun finishLocationSuccess(loc: Location) {
        val res = pendingLocationResult
        cancelPendingLocationRequest()
        res?.success(
            mapOf(
                "latitude" to loc.latitude,
                "longitude" to loc.longitude
            )
        )
    }

    private fun finishLocationError(code: String, message: String) {
        val res = pendingLocationResult
        cancelPendingLocationRequest()
        res?.error(code, message, null)
    }
}
