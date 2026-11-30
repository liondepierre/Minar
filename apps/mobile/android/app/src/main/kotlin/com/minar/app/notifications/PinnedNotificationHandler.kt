package com.minar.app.notifications

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.Build
import android.os.SystemClock
import android.util.Log
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.dexterous.flutterlocalnotifications.MinarScheduledNotificationAccess
import com.minar.app.MainActivity
import com.minar.app.R
import org.json.JSONObject
import java.util.Calendar

object PinnedNotificationHandler {
    private const val TAG = "MinarPinned"
    private const val PREFS = "minar_pinned_prefs"
    private const val DATA = "data"
    private const val ENABLED = "is_pinned_enabled"
    private const val MUTED = "muted_epoch"
    private const val ID = 9001
    private const val CHANNEL = "minar_pinned_prayer"
    private const val REFRESH = "com.minar.app.PINNED_REFRESH"
    private const val DISMISS = "com.minar.app.PINNED_DISMISS"
    private const val MUTE = "com.minar.app.PINNED_MUTE"
    const val UNPIN = "com.minar.app.PINNED_UNPIN"
    const val SWIPED = "com.minar.app.PINNED_DISMISS"

    private data class Prayer(
        val timestamp: Long, val tr: String, val en: String, val ar: String,
        val time: String, val alertId: Int
    )
    private data class Day(val date: Long, val hijri: String, val prayers: List<Prayer>)
    private data class Snapshot(
        val today: Day?, val next: Prayer?, val progress: Int, val nextUpdate: Long?
    )

    private fun prefs(context: Context): android.content.SharedPreferences {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.contains(ENABLED)) {
            val legacy = context.getSharedPreferences("minar_pinned_native", Context.MODE_PRIVATE)
            val data = legacy.getString(DATA, null)
            prefs.edit().putBoolean(ENABLED, data != null)
                .putString(DATA, data).putLong(MUTED, legacy.getLong(MUTED, 0)).apply()
            NotificationManagerCompat.from(context).cancel(888)
        }
        return prefs
    }
    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(ENABLED, false)
    fun mutedEpoch(context: Context): Long = prefs(context).getLong(MUTED, 0)

    fun saveAndPost(context: Context, data: JSONObject, enable: Boolean) {
        data.getJSONArray("days")
        val prefs = prefs(context)
        if (!enable && !prefs.getBoolean(ENABLED, false)) return
        prefs.edit().putBoolean(ENABLED, true).putString(DATA, data.toString()).apply()
        post(context, data)
    }

    fun cancel(context: Context) {
        prefs(context).edit().putBoolean(ENABLED, false).remove(DATA).apply()
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.cancel(broadcast(context, REFRESH))
        NotificationManagerCompat.from(context).cancel(ID)
    }

    fun receive(context: Context, intent: Intent?) {
        if (intent?.action == UNPIN) {
            cancel(context)
            return
        }
        if (!isEnabled(context)) return
        val raw = prefs(context).getString(DATA, null) ?: return
        try {
            val data = JSONObject(raw)
            if (intent?.action == MUTE) {
                val next = snapshot(data, System.currentTimeMillis()).next
                if (next != null && data.optBoolean("alertsEnabled") &&
                    intent.getLongExtra("prayer_epoch", 0) == next.timestamp) {
                    prefs(context).edit().putLong(MUTED, next.timestamp).apply()
                    MinarScheduledNotificationAccess.cancel(context, next.alertId)
                }
            }
            post(context, data)
        } catch (error: Exception) {
            Log.e(TAG, "Failed to restore pinned notification", error)
        }
    }

    private fun snapshot(data: JSONObject, now: Long): Snapshot {
        val daysJson = data.getJSONArray("days")
        val days = (0 until daysJson.length()).map { dayIndex ->
            val day = daysJson.getJSONObject(dayIndex)
            val items = day.getJSONArray("prayers")
            Day(day.getLong("date"), day.optString("hijriDate"),
                (0 until items.length()).map { index ->
                    val prayer = items.getJSONObject(index)
                    Prayer(prayer.getLong("timestamp"), prayer.getString("tr"),
                        prayer.getString("en"), prayer.getString("ar"),
                        prayer.getString("time"), prayer.getInt("alertId"))
                })
        }
        val start = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val today = days.firstOrNull { it.date == start }
        val prayers = days.flatMap { it.prayers }.sortedBy { it.timestamp }
        val nextIndex = prayers.indexOfFirst { it.timestamp > now }
        val next = prayers.getOrNull(nextIndex)
        val previous = if (nextIndex > 0) prayers[nextIndex - 1] else null
        val progress = if (previous != null && next != null && next.timestamp > previous.timestamp) {
            (((now - previous.timestamp).toDouble() / (next.timestamp - previous.timestamp)) * 100)
                .toInt().coerceIn(0, 100)
        } else 0
        val nextUpdate = (days.map { it.date } + prayers.map { it.timestamp })
            .filter { it > now }.minOrNull()
        return Snapshot(today, next, progress, nextUpdate)
    }

    private fun broadcast(context: Context, action: String, prayerEpoch: Long = 0): PendingIntent =
        PendingIntent.getBroadcast(context, 0,
            Intent(context, if (action == DISMISS || action == UNPIN)
                PinnedNotificationDismissReceiver::class.java else PinnedNotificationBootReceiver::class.java).setAction(action)
                .putExtra("prayer_epoch", prayerEpoch),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    private fun schedule(context: Context, whenMs: Long?) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = broadcast(context, REFRESH)
        alarm.cancel(pending)
        if (whenMs == null) return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarm.canScheduleExactAlarms()) {
            alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, whenMs, pending)
        } else {
            alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, whenMs, pending)
        }
    }

    private fun label(prayer: Prayer, format: String): String = when (format) {
        "turkish" -> prayer.tr
        "arabic" -> "${prayer.tr} (${prayer.ar})"
        else -> "${prayer.tr} (${prayer.en})"
    }

    private fun accent(name: String): Pair<Int, Int> = when (name) {
        "emerald" -> Pair(Color.rgb(74, 222, 128), R.drawable.widget_accent_emerald)
        "white" -> Pair(Color.WHITE, R.drawable.widget_accent_white)
        "blue" -> Pair(Color.rgb(96, 165, 250), R.drawable.widget_accent_blue)
        "rose" -> Pair(Color.rgb(244, 114, 182), R.drawable.widget_accent_rose)
        else -> Pair(Color.rgb(242, 210, 139), R.drawable.widget_gold_pill)
    }

    private fun surface(name: String): Int = when (name) {
        "navy" -> Color.rgb(18, 26, 45)
        "amoled" -> Color.BLACK
        else -> Color.rgb(28, 32, 40)
    }

    private fun progressBitmap(progress: Int, accent: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(300, 3, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawColor(Color.rgb(50, 55, 66))
        val paint = android.graphics.Paint().apply { color = accent }
        canvas.drawRect(0f, 0f, progress.coerceIn(0, 100) * 3f, 3f, paint)
        return bitmap
    }

    private fun fillView(context: Context, view: RemoteViews, data: JSONObject,
                         snapshot: Snapshot, accent: Int, expanded: Boolean) {
        val next = snapshot.next
        val valid = snapshot.today != null && next != null
        val location = data.optString("location")
        val style = data.optString("style", "next")
        val title = if (valid && style == "compact")
                        "${label(next!!, data.optString("labelFormat", "dual"))} · ${next.time}"
                    else if (valid) label(next!!, data.optString("labelFormat", "dual"))
                    else data.optString("refreshLabel", "Open Minar to update prayer times")
        val fontScale = context.resources.configuration.fontScale
        view.setTextViewTextSize(R.id.notif_title, TypedValue.COMPLEX_UNIT_DIP,
            (14f * fontScale).coerceAtMost(18f))
        view.setTextViewTextSize(R.id.notif_countdown, TypedValue.COMPLEX_UNIT_DIP,
            (13f * fontScale).coerceAtMost(18f))
        view.setTextViewTextSize(R.id.notif_subtitle, TypedValue.COMPLEX_UNIT_DIP,
            ((if (style == "compact" || style == "schedule") 10f else 11f) * fontScale)
                .coerceAtMost(if (style == "compact" || style == "schedule") 11f else 14f))
        view.setTextViewTextSize(R.id.notif_time, TypedValue.COMPLEX_UNIT_DIP,
            (11f * fontScale).coerceAtMost(14f))
        view.setTextViewText(R.id.notif_title, title)
        view.setTextViewText(R.id.notif_time,
            if (valid && style != "compact" && style != "schedule") next!!.time else "")
        val subtitle = when {
            !valid -> ""
            style == "schedule" || style == "compact" ->
                snapshot.today!!.prayers.joinToString("  ") { it.time }
            style == "minimal" -> snapshot.today!!.hijri
            else -> data.optString("subtitle", location)
        }
        view.setTextViewText(R.id.notif_subtitle, subtitle)
        view.setViewVisibility(R.id.notif_countdown, if (valid) View.VISIBLE else View.GONE)
        if (valid) {
            view.setTextColor(R.id.notif_countdown, accent)
            view.setChronometer(R.id.notif_countdown,
                SystemClock.elapsedRealtime() + next!!.timestamp - System.currentTimeMillis(), null, true)
            view.setChronometerCountDown(R.id.notif_countdown, true)
        }
        view.setImageViewBitmap(R.id.notif_progress, progressBitmap(snapshot.progress, accent))
        val background = surface(data.optString("theme", "pixel"))
        view.setInt(R.id.notif_root, "setBackgroundColor", background)
        if (expanded) view.setInt(R.id.notif_expanded_root, "setBackgroundColor", background)
    }

    private fun post(context: Context, data: JSONObject) {
        val now = System.currentTimeMillis()
        val state = snapshot(data, now)
        schedule(context, state.nextUpdate)
        val nm = NotificationManagerCompat.from(context)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(CHANNEL, "Pinned Prayer Schedule",
                NotificationManager.IMPORTANCE_LOW).apply {
                description = "Shows current prayer times in the notification shade"
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(channel)
        }
        val open = PendingIntent.getActivity(context, ID,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val (accentColor, accentBackground) = accent(data.optString("accent", "gold"))
        val next = state.next
        val valid = state.today != null && next != null
        val title = if (valid) label(next!!, data.optString("labelFormat", "dual"))
                    else data.optString("refreshLabel", "Open Minar to update prayer times")
        val builder = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notif_transparent)
            .setContentTitle(if (valid) "$title · ${next!!.time}" else title)
            .setContentText(data.optString("location"))
            .setContentIntent(open)
            .setDeleteIntent(broadcast(context, DISMISS))
            .setOngoing(true)
            .setAutoCancel(false)
            .setSilent(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setColor(accentColor)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setWhen(next?.timestamp ?: now)
            .setUsesChronometer(valid)
            .setChronometerCountDown(true)

        if (data.optString("style") == "native") {
            if (valid) {
                builder.setWhen(next!!.timestamp).setShowWhen(true)
                    .setUsesChronometer(true).setChronometerCountDown(true)
            } else builder.setShowWhen(false)
            val inbox = NotificationCompat.InboxStyle()
            state.today?.prayers?.forEach { prayer ->
                inbox.addLine("${label(prayer, data.optString("labelFormat", "dual"))}   ${prayer.time}")
            }
            builder.setStyle(inbox)
        } else {
            builder.setShowWhen(false)
            val collapsed = RemoteViews(context.packageName, R.layout.notif_minar_collapsed)
            fillView(context, collapsed, data, state, accentColor, false)
            builder.setStyle(NotificationCompat.DecoratedCustomViewStyle())
                .setCustomContentView(collapsed)
            if (data.optString("style") == "schedule") {
                val config = context.resources.configuration
                val grid = config.smallestScreenWidthDp <= 360 || config.fontScale >= 1.25f
                val expanded = RemoteViews(context.packageName,
                    if (grid) R.layout.notif_minar_expanded_grid else R.layout.notif_minar_expanded)
                fillView(context, expanded, data, state, accentColor, true)
                val ids = intArrayOf(R.id.notif_slot_0, R.id.notif_slot_1, R.id.notif_slot_2,
                    R.id.notif_slot_3, R.id.notif_slot_4, R.id.notif_slot_5)
                ids.forEachIndexed { index, id ->
                    val prayer = state.today?.prayers?.getOrNull(index)
                    expanded.setTextViewText(id, if (prayer == null) "" else "${prayer.tr}\n${prayer.time}")
                    if (prayer != null && prayer.timestamp == next?.timestamp) {
                        expanded.setTextColor(id, accentColor)
                        expanded.setInt(id, "setBackgroundResource", accentBackground)
                    }
                }
                builder.setCustomBigContentView(expanded)
            }
        }
        if (valid && data.optBoolean("alertsEnabled") && mutedEpoch(context) != next!!.timestamp) {
            builder.addAction(0, data.optString("muteLabel", "Mute next"),
                broadcast(context, MUTE, next.timestamp))
        }
        builder.addAction(0, data.optString("openLabel", "Open app"), open)
        builder.addAction(0, data.optString("unpinLabel", "Unpin"), broadcast(context, UNPIN))
        if (!nm.areNotificationsEnabled()) {
            Log.w(TAG, "Pinned notification not posted: notifications are disabled")
            return
        }
        try {
            nm.notify(ID, builder.build())
        } catch (error: SecurityException) {
            Log.e(TAG, "Pinned notification permission denied", error)
        }
    }
}
