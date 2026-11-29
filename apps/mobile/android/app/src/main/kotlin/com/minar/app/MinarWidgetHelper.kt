package com.minar.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

object MinarWidgetHelper {
    private const val PREFS_NAME = "minar_widget_storage"
    private const val KEY_WIDGET_DATA = "widget_json_payload"

    private const val INK = 0xFF21332E.toInt()
    private const val MUTED = 0xFF6D7F75.toInt()
    private const val ACCENT = 0xFF217563.toInt()
    private const val ON_ACCENT_MUTED = 0xFFE3F4EA.toInt()
    private const val WHITE = 0xFFFFFFFF.toInt()

    fun saveAndBroadcastData(context: Context, data: Map<String, Any?>) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit().putString(KEY_WIDGET_DATA, JSONObject(data).toString()).apply()
        updateAllWidgets(context)
    }

    fun updateAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        fun ids(cls: Class<*>) = manager.getAppWidgetIds(ComponentName(context, cls))
        ids(MinarNextPrayerWidget::class.java).forEach { updateNextPrayerWidget(context, manager, it) }
        ids(MinarTimetableWidget::class.java).forEach { updateTimetableWidget(context, manager, it) }
        ids(MinarVerticalWidget::class.java).forEach { updateVerticalWidget(context, manager, it) }
        ids(MinarBarWidget::class.java).forEach { updateBarWidget(context, manager, it) }
    }

    private fun data(context: Context): JSONObject? =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_WIDGET_DATA, null)?.let { runCatching { JSONObject(it) }.getOrNull() }

    private fun launchIntent(context: Context): PendingIntent {
        val intent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java)
        return PendingIntent.getActivity(
            context, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun prayers(json: JSONObject): List<JSONObject> {
        val array = json.optJSONArray("prayers") ?: JSONArray()
        return (0 until minOf(array.length(), 6)).map { array.getJSONObject(it) }
    }


    fun updateNextPrayerWidget(context: Context, manager: AppWidgetManager, id: Int) {
        val views = RemoteViews(context.packageName, R.layout.horizon_next)
        views.setOnClickPendingIntent(R.id.hz_next_root, launchIntent(context))
        data(context)?.let { json ->
            val city = json.optString("city")
            views.setTextViewText(R.id.hz_next_place, "Minar · $city")
            views.setTextViewText(R.id.hz_next_hijri, json.optString("hijriShort"))
            views.setTextViewText(R.id.hz_next_label, json.optString("nextLabel"))
            views.setTextViewText(R.id.hz_next_name, json.optString("nextName"))
            views.setTextViewText(R.id.hz_next_time, json.optString("nextTime"))
            views.setTextViewText(R.id.hz_next_arabic, json.optString("nextArabic"))
            views.setTextViewText(R.id.hz_next_remaining, json.optString("nextRemaining"))
            views.setProgressBar(R.id.hz_next_progress, 100, json.optInt("progress"), false)
            views.setTextViewText(R.id.hz_next_prev, json.optString("previousPrayer"))
            views.setTextViewText(R.id.hz_next_after, json.optString("followingPrayer"))
        }
        manager.updateAppWidget(id, views)
    }

    fun updateTimetableWidget(context: Context, manager: AppWidgetManager, id: Int) {
        val views = RemoteViews(context.packageName, R.layout.horizon_timetable)
        views.setOnClickPendingIntent(R.id.hz_tt_root, launchIntent(context))
        data(context)?.let { json ->
            views.setTextViewText(R.id.hz_tt_title, json.optString("todayLabel"))
            views.setTextViewText(R.id.hz_tt_date, json.optString("dateShort"))
            val cells = intArrayOf(R.id.hz_tt_cell_0, R.id.hz_tt_cell_1, R.id.hz_tt_cell_2, R.id.hz_tt_cell_3, R.id.hz_tt_cell_4, R.id.hz_tt_cell_5)
            val names = intArrayOf(R.id.hz_tt_name_0, R.id.hz_tt_name_1, R.id.hz_tt_name_2, R.id.hz_tt_name_3, R.id.hz_tt_name_4, R.id.hz_tt_name_5)
            val times = intArrayOf(R.id.hz_tt_time_0, R.id.hz_tt_time_1, R.id.hz_tt_time_2, R.id.hz_tt_time_3, R.id.hz_tt_time_4, R.id.hz_tt_time_5)
            prayers(json).forEachIndexed { i, p ->
                val active = p.optBoolean("isNext")
                views.setTextViewText(names[i], p.optString("name"))
                views.setTextViewText(times[i], p.optString("time"))
                views.setInt(cells[i], "setBackgroundResource", if (active) R.drawable.horizon_active_cell else 0)
                views.setTextColor(names[i], if (active) ON_ACCENT_MUTED else MUTED)
                views.setTextColor(times[i], if (active) WHITE else INK)
            }
        }
        manager.updateAppWidget(id, views)
    }

    fun updateVerticalWidget(context: Context, manager: AppWidgetManager, id: Int) {
        val views = RemoteViews(context.packageName, R.layout.horizon_list)
        views.setOnClickPendingIntent(R.id.hz_list_root, launchIntent(context))
        data(context)?.let { json ->
            views.setTextViewText(R.id.hz_list_place, json.optString("city"))
            views.setTextViewText(R.id.hz_list_hijri, json.optString("hijriShort"))
            val names = intArrayOf(R.id.hz_list_name_0, R.id.hz_list_name_1, R.id.hz_list_name_2, R.id.hz_list_name_3, R.id.hz_list_name_4, R.id.hz_list_name_5)
            val arabic = intArrayOf(R.id.hz_list_ar_0, R.id.hz_list_ar_1, R.id.hz_list_ar_2, R.id.hz_list_ar_3, R.id.hz_list_ar_4, R.id.hz_list_ar_5)
            val times = intArrayOf(R.id.hz_list_time_0, R.id.hz_list_time_1, R.id.hz_list_time_2, R.id.hz_list_time_3, R.id.hz_list_time_4, R.id.hz_list_time_5)
            prayers(json).forEachIndexed { i, p ->
                val color = if (p.optBoolean("isNext")) ACCENT else INK
                views.setTextViewText(names[i], p.optString("name"))
                views.setTextViewText(arabic[i], p.optString("arabic"))
                views.setTextViewText(times[i], p.optString("time"))
                views.setTextColor(names[i], color)
                views.setTextColor(times[i], color)
            }
        }
        manager.updateAppWidget(id, views)
    }

    fun updateBarWidget(context: Context, manager: AppWidgetManager, id: Int) {
        val views = RemoteViews(context.packageName, R.layout.horizon_bar)
        views.setOnClickPendingIntent(R.id.hz_bar_root, launchIntent(context))
        data(context)?.let { json ->
            val names = intArrayOf(R.id.hz_bar_name_0, R.id.hz_bar_name_1, R.id.hz_bar_name_2, R.id.hz_bar_name_3, R.id.hz_bar_name_4, R.id.hz_bar_name_5)
            val times = intArrayOf(R.id.hz_bar_time_0, R.id.hz_bar_time_1, R.id.hz_bar_time_2, R.id.hz_bar_time_3, R.id.hz_bar_time_4, R.id.hz_bar_time_5)
            prayers(json).forEachIndexed { i, p ->
                views.setTextViewText(names[i], p.optString("name"))
                views.setTextViewText(times[i], p.optString("time"))
                views.setTextColor(times[i], if (p.optBoolean("isNext")) ACCENT else INK)
            }
        }
        manager.updateAppWidget(id, views)
    }
}
