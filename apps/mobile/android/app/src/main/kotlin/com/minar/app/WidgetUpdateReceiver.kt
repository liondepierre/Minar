package com.minar.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetScheduler
import org.json.JSONArray

object WidgetUpdateScheduler {
    const val ACTION_TRANSITION_UPDATE = "com.minar.app.WIDGET_TRANSITION_UPDATE"
    private const val PREFS_NAME = "minar_widget_alarm_prefs"
    private const val KEY_TIMES = "coalesced_update_times"
    private const val REQUEST_CODE = 7401
    private const val MAX_SCHEDULE_MS = 3L * 24L * 60L * 60L * 1000L

    internal val widgetReceivers: List<Class<*>> = listOf(
        HeroWidgetReceiver::class.java,
        TimelineWidgetReceiver::class.java,
        DashboardWidgetReceiver::class.java,
        ArcWidgetReceiver::class.java,
        PillWidgetReceiver::class.java,
    )

    fun placedProviders(context: Context): List<Pair<Class<*>, IntArray>> {
        val appContext = context.applicationContext
        val manager = AppWidgetManager.getInstance(appContext)
        val placed = mutableListOf<Pair<Class<*>, IntArray>>()
        for (receiver in widgetReceivers) {
            val ids = manager.getAppWidgetIds(ComponentName(appContext, receiver))
            if (ids.isNotEmpty()) {
                placed.add(receiver to ids)
            }
        }
        return placed
    }

    fun hasPlacedWidgets(context: Context): Boolean = placedProviders(context).isNotEmpty()

    fun isProviderPlaced(context: Context, receiver: Class<*>): Boolean {
        val appContext = context.applicationContext
        val ids = AppWidgetManager.getInstance(appContext)
            .getAppWidgetIds(ComponentName(appContext, receiver))
        return ids.isNotEmpty()
    }

    fun cancelLegacyPerProviderAlarms(context: Context) {
        val appContext = context.applicationContext
        for (receiver in widgetReceivers) {
            HomeWidgetScheduler.cancel(appContext, receiver.name)
        }
    }

    fun schedule(context: Context, updateTimes: List<Long>) {
        val appContext = context.applicationContext
        cancelLegacyPerProviderAlarms(appContext)
        if (!hasPlacedWidgets(appContext)) {
            cancel(appContext)
            return
        }
        val now = System.currentTimeMillis()
        val cutoff = now + MAX_SCHEDULE_MS
        val upcoming = updateTimes.filter { it > now && it <= cutoff }.distinct().sorted()
        if (upcoming.isEmpty()) {
            cancel(appContext)
            return
        }
        saveTimes(appContext, upcoming)
        armNext(appContext, upcoming.first())
    }

    fun cancel(context: Context) {
        val appContext = context.applicationContext
        cancelLegacyPerProviderAlarms(appContext)
        val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        val pending = createPendingIntent(appContext, PendingIntent.FLAG_NO_CREATE)
        if (alarmManager != null && pending != null) {
            alarmManager.cancel(pending)
            pending.cancel()
        }
        appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_TIMES)
            .apply()
    }

    fun updatePlacedWidgets(context: Context): Boolean {
        val appContext = context.applicationContext
        val placed = placedProviders(appContext)
        if (placed.isEmpty()) return false
        for ((receiver, ids) in placed) {
            val intent = Intent(appContext, receiver).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                putExtra(HomeWidgetPlugin.TRIGGERED_FROM_HOME_WIDGET, true)
            }
            appContext.sendBroadcast(intent)
        }
        return true
    }

    fun pruneAndArmNext(context: Context, catchUp: Boolean) {
        val appContext = context.applicationContext
        val times = loadTimes(appContext)
        if (times.isEmpty()) {
            cancel(appContext)
            return
        }
        if (!hasPlacedWidgets(appContext)) {
            cancel(appContext)
            return
        }
        val now = System.currentTimeMillis()
        if (catchUp && times.any { it <= now }) {
            updatePlacedWidgets(appContext)
        }
        val cutoff = now + MAX_SCHEDULE_MS
        val upcoming = times.filter { it > now && it <= cutoff }.distinct().sorted()
        if (upcoming.isEmpty()) {
            cancel(appContext)
            return
        }
        saveTimes(appContext, upcoming)
        armNext(appContext, upcoming.first())
    }

    private fun armNext(context: Context, triggerAtMillis: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pending = createPendingIntent(context, PendingIntent.FLAG_UPDATE_CURRENT) ?: return
        when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pending
                    )
                } else {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pending
                    )
                }
            }
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M -> {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pending
                )
            }
            else -> {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
            }
        }
    }

    private fun createPendingIntent(context: Context, flags: Int): PendingIntent? {
        val intent = Intent(context, WidgetUpdateReceiver::class.java).apply {
            action = ACTION_TRANSITION_UPDATE
        }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            flags or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun saveTimes(context: Context, times: List<Long>) {
        val array = JSONArray()
        for (time in times) array.put(time)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_TIMES, array.toString())
            .apply()
    }

    private fun loadTimes(context: Context): List<Long> {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_TIMES, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).mapNotNull { index ->
                val value = array.optLong(index, -1L)
                if (value > 0L) value else null
            }
        } catch (_: Exception) {
            emptyList()
        }
    }
}

class WidgetUpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        when (intent?.action) {
            WidgetUpdateScheduler.ACTION_TRANSITION_UPDATE -> {
                if (WidgetUpdateScheduler.updatePlacedWidgets(context)) {
                    WidgetUpdateScheduler.pruneAndArmNext(context, catchUp = false)
                } else {
                    WidgetUpdateScheduler.cancel(context)
                }
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                WidgetUpdateScheduler.pruneAndArmNext(context, catchUp = true)
            }
        }
    }
}
