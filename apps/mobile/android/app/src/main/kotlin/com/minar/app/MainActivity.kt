package com.minar.app

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.widget.RemoteViews
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val LOCATION_CHANNEL = "com.minar.app/location"
        private const val REQ_COARSE_LOCATION = 9101
        private const val NOTIFICATION_CHANNEL = "com.minar.app/pinned_notification"
        private const val PINNED_NOTIF_ID = 888
        private const val PINNED_CHANNEL_ID = "minar_pinned_v4"

        data class PinnedContent(val label: String, val time: String, val remaining: String, val style: String, val names: List<String>, val times: List<String>, val nextIndex: Int)
        var lastPinned: PinnedContent? = null

        fun postPinnedNotification(context: Context, content: PinnedContent) {
            lastPinned = content
            val nm = NotificationManagerCompat.from(context)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                nm.deleteNotificationChannel("minar_pinned_v3")
                nm.deleteNotificationChannel("minar_pinned_v2")
                nm.deleteNotificationChannel("minar_pinned_channel")

                val channel = NotificationChannel(
                    PINNED_CHANNEL_ID,
                    "Pinned Prayer Schedule",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Shows current prayer times in the notification shade"
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                }
                nm.createNotificationChannel(channel)
            }

            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val pendingIntent = PendingIntent.getActivity(
                context,
                PINNED_NOTIF_ID,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val deleteIntent = Intent(context, PinnedNotificationRestoreReceiver::class.java)
            val deletePendingIntent = PendingIntent.getBroadcast(
                context,
                PINNED_NOTIF_ID,
                deleteIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val view = when (content.style) {
                "schedule" -> RemoteViews(context.packageName, R.layout.horizon_notification_schedule).apply {
                    val ids = intArrayOf(R.id.notif_prayer_0, R.id.notif_prayer_1, R.id.notif_prayer_2, R.id.notif_prayer_3, R.id.notif_prayer_4, R.id.notif_prayer_5)
                    ids.forEachIndexed { index, id ->
                        val name = content.names.getOrNull(index) ?: ""
                        val shortName = if (name.length > 5) name.take(3) else name
                        val time = content.times.getOrNull(index) ?: ""
                        setTextViewText(id, if (shortName.isEmpty() && time.isEmpty()) "" else "$shortName\n$time")
                        setTextColor(id, ContextCompat.getColor(context, if (index == content.nextIndex) R.color.notif_accent else R.color.notif_text))
                    }
                }
                "compact" -> RemoteViews(context.packageName, R.layout.horizon_notification_compact).apply {
                    setTextViewText(R.id.notif_compact_label, "${content.label} · ${content.time}")
                    setTextViewText(R.id.notif_compact_times, content.times.joinToString("  ·  "))
                }
                else -> RemoteViews(context.packageName, R.layout.horizon_notification).apply {
                    setTextViewText(R.id.hz_notif_label, content.label)
                    setTextViewText(R.id.hz_notif_time, content.time)
                    setTextViewText(R.id.hz_notif_remaining, content.remaining)
                }
            }

            // No big content view: the notification can never open expanded.
            val builder = NotificationCompat.Builder(context, PINNED_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_notif_transparent)
                .setStyle(NotificationCompat.DecoratedCustomViewStyle())
                .setCustomContentView(view)
                .setContentTitle(content.label)
                .setContentText("${content.time} · ${content.remaining}")
                .setOngoing(true)
                .setAutoCancel(false)
                .setSilent(true)
                .setShowWhen(false)
                .setOnlyAlertOnce(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setContentIntent(pendingIntent)
                .setDeleteIntent(deletePendingIntent)
                .setColor(0xFF217563.toInt())
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)

            val notif = builder.build()
            notif.flags = notif.flags or
                android.app.Notification.FLAG_ONGOING_EVENT or
                android.app.Notification.FLAG_NO_CLEAR

            try {
                nm.notify(PINNED_NOTIF_ID, notif)
            } catch (_: SecurityException) {}
        }

        fun cancelTableNotification(context: Context) {
            lastPinned = null
            val nm = NotificationManagerCompat.from(context)
            nm.cancel(PINNED_NOTIF_ID)
        }
    }

    private var pendingLocationResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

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
                    "showPinnedNotification" -> {
                        val label = call.argument<String>("label")
                        val time = call.argument<String>("time")
                        val remaining = call.argument<String>("remaining")
                        if (label != null && time != null && remaining != null) {
                            val style = call.argument<String>("style") ?: "next"
                            val names = call.argument<List<String>>("names") ?: emptyList()
                            val times = call.argument<List<String>>("times") ?: emptyList()
                            val nextIndex = call.argument<Int>("nextIndex") ?: -1
                            postPinnedNotification(this, PinnedContent(label, time, remaining, style, names, times, nextIndex))
                            result.success(true)
                        } else {
                            result.error("INVALID_ARGS", "Missing notification text", null)
                        }
                    }
                    "cancelPinnedTable" -> {
                        cancelTableNotification(this)
                        result.success(true)
                    }
                    "getLocalTimeZone" -> {
                        result.success(java.util.TimeZone.getDefault().id)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.minar.app/widget")
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidgets") {
                    @Suppress("UNCHECKED_CAST")
                    val arguments = call.arguments as? Map<String, Any?>
                    if (arguments != null) {
                        MinarWidgetHelper.saveAndBroadcastData(this, arguments)
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGS", "Missing widget arguments", null)
                    }
                } else {
                    result.notImplemented()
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
                        result.success(mapOf(
                            "version" to packageInfo.versionName,
                            "build" to packageInfo.longVersionCode.toInt()
                        ))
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
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            result.success(packageManager.canRequestPackageInstalls())
                        } else {
                            result.success(true)
                        }
                    }
                    "openInstallPermissionSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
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
                        val filePath = call.argument<String>("filePath")
                        val version = call.argument<String>("version")
                        if (filePath != null && version != null) {
                            installApk(filePath, version, result)
                        } else {
                            result.error("INVALID_ARGS", "Missing filePath or version", null)
                        }
                    }
                    "validateApk" -> {
                        val filePath = call.argument<String>("filePath")
                        val version = call.argument<String>("version")
                        result.success(filePath != null && version != null && isValidUpdate(filePath, version))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun isValidUpdate(filePath: String, version: String): Boolean {
        return try {
            val file = java.io.File(filePath).canonicalFile
            if (file.parentFile != cacheDir.canonicalFile || !file.isFile) return false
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
        pendingLocationResult = null
        res?.success(
            mapOf(
                "latitude" to loc.latitude,
                "longitude" to loc.longitude
            )
        )
    }

    private fun finishLocationError(code: String, message: String) {
        val res = pendingLocationResult
        pendingLocationResult = null
        res?.error(code, message, null)
    }
}
