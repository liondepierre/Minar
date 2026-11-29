package com.minar.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

object MinarWidgetHelper {
    private const val PREFS_NAME = "minar_widget_storage"
    private const val KEY_WIDGET_DATA = "widget_json_payload"

    private data class Palette(val background: Int, val ink: Int, val muted: Int, val accent: Int, val fill: Int)

    private fun palette(json: JSONObject): Palette {
        val light = json.optString("widgetStyle") == "light"
        val background = when (json.optString("widgetStyle")) {
            "light" -> R.drawable.horizon_card
            "transparent" -> R.drawable.horizon_card_transparent
            else -> when (json.optString("appTheme")) {
                "amoled" -> R.drawable.horizon_card_amoled
                "emerald" -> R.drawable.horizon_card_emerald
                "royal" -> R.drawable.horizon_card_royal
                else -> R.drawable.horizon_card_midnight
            }
        }
        val fill = when (json.optString("appAccent")) {
            "emerald" -> 0xFF4ADE80.toInt()
            "white" -> 0xFFFFFFFF.toInt()
            "blue" -> 0xFF60A5FA.toInt()
            "rose" -> 0xFFF472B6.toInt()
            else -> 0xFFE8C582.toInt()
        }
        val accent = if (!light) fill else when (json.optString("appAccent")) {
            "emerald" -> 0xFF176B43.toInt()
            "white" -> 0xFF354946.toInt()
            "blue" -> 0xFF235E9B.toInt()
            "rose" -> 0xFF9A3765.toInt()
            else -> 0xFF76531C.toInt()
        }
        return Palette(background, if (light) 0xFF21332E.toInt() else 0xFFF3F5F8.toInt(),
            if (light) 0xFF61736A.toInt() else 0xFFB2C0D0.toInt(), accent, fill)
    }

    private fun dimension(manager: AppWidgetManager, id: Int, key: String, fallback: Int): Int {
        val value = manager.getAppWidgetOptions(id).getInt(key, 0)
        return if (value > 0) value else fallback
    }

    private fun textSize(json: JSONObject, base: Float, fit: Float): Float {
        val scale = when (json.optString("textSize")) { "large" -> 1.15f; "xlarge" -> 1.3f; else -> 1f }
        return base * scale * fit.coerceIn(0.75f, 1.25f)
    }

    private fun size(views: RemoteViews, id: Int, value: Float) =
        views.setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_SP, value)

    private fun padding(context: Context, views: RemoteViews, id: Int, dp: Int) {
        val pixels = (dp * context.resources.displayMetrics.density).toInt()
        views.setViewPadding(id, pixels, pixels, pixels, pixels)
    }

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
            val colors = palette(json)
            val width = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 180)
            val height = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 150)
            val fit = minOf(width / 180f, height / 150f)
            views.setInt(R.id.hz_next_root, "setBackgroundResource", colors.background)
            padding(context, views, R.id.hz_next_root, if (height < 140 || width < 170) 8 else 17)
            views.setViewVisibility(R.id.hz_next_header, if (json.optBoolean("showHeader", true) && height >= 125) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.hz_next_footer, if (height >= 140) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.hz_next_progress, if (height >= 140) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.hz_next_arabic, if (width >= 170) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.hz_next_remaining, if (width >= 160) View.VISIBLE else View.GONE)
            for (text in intArrayOf(R.id.hz_next_place, R.id.hz_next_hijri, R.id.hz_next_prev, R.id.hz_next_after)) views.setTextColor(text, colors.muted)
            for (text in intArrayOf(R.id.hz_next_name, R.id.hz_next_time, R.id.hz_next_remaining)) views.setTextColor(text, colors.ink)
            for (text in intArrayOf(R.id.hz_next_label, R.id.hz_next_arabic)) views.setTextColor(text, colors.accent)
            size(views, R.id.hz_next_name, textSize(json, 24f, fit))
            size(views, R.id.hz_next_time, textSize(json, 34f, fit))
            size(views, R.id.hz_next_remaining, textSize(json, 11f, fit))
            size(views, R.id.hz_next_arabic, textSize(json, 23f, fit))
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
            val colors = palette(json)
            val width = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 300)
            val height = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 100)
            val fit = minOf(width / 300f, height / 100f)
            views.setInt(R.id.hz_tt_root, "setBackgroundResource", colors.background)
            padding(context, views, R.id.hz_tt_root, if (height < 90) 6 else 13)
            views.setViewVisibility(R.id.hz_tt_header, if (json.optBoolean("showHeader", true) && height >= 90) View.VISIBLE else View.GONE)
            views.setTextColor(R.id.hz_tt_title, colors.muted)
            views.setTextColor(R.id.hz_tt_date, colors.muted)
            views.setTextViewText(R.id.hz_tt_title, json.optString("todayLabel"))
            views.setTextViewText(R.id.hz_tt_date, json.optString("dateShort"))
            val cells = intArrayOf(R.id.hz_tt_cell_0, R.id.hz_tt_cell_1, R.id.hz_tt_cell_2, R.id.hz_tt_cell_3, R.id.hz_tt_cell_4, R.id.hz_tt_cell_5)
            val names = intArrayOf(R.id.hz_tt_name_0, R.id.hz_tt_name_1, R.id.hz_tt_name_2, R.id.hz_tt_name_3, R.id.hz_tt_name_4, R.id.hz_tt_name_5)
            val times = intArrayOf(R.id.hz_tt_time_0, R.id.hz_tt_time_1, R.id.hz_tt_time_2, R.id.hz_tt_time_3, R.id.hz_tt_time_4, R.id.hz_tt_time_5)
            prayers(json).forEachIndexed { i, p ->
                val active = p.optBoolean("isNext")
                views.setTextViewText(names[i], p.optString("name"))
                views.setTextViewText(times[i], p.optString("time"))
                views.setInt(cells[i], "setBackgroundColor", if (active) colors.fill else 0x00000000)
                views.setTextColor(names[i], if (active) 0xFF21332E.toInt() else colors.muted)
                views.setTextColor(times[i], if (active) 0xFF21332E.toInt() else colors.ink)
                size(views, names[i], textSize(json, 8f, fit))
                size(views, times[i], textSize(json, 11f, fit))
            }
        }
        manager.updateAppWidget(id, views)
    }

    fun updateVerticalWidget(context: Context, manager: AppWidgetManager, id: Int) {
        val views = RemoteViews(context.packageName, R.layout.horizon_list)
        views.setOnClickPendingIntent(R.id.hz_list_root, launchIntent(context))
        data(context)?.let { json ->
            val colors = palette(json)
            val width = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 180)
            val height = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 230)
            val fit = minOf(width / 180f, height / 230f)
            views.setInt(R.id.hz_list_root, "setBackgroundResource", colors.background)
            padding(context, views, R.id.hz_list_root, if (height < 210 || width < 180) 8 else 17)
            views.setViewVisibility(R.id.hz_list_header, if (json.optBoolean("showHeader", true) && height >= 210) View.VISIBLE else View.GONE)
            views.setTextColor(R.id.hz_list_place, colors.muted)
            views.setTextColor(R.id.hz_list_hijri, colors.muted)
            views.setTextViewText(R.id.hz_list_place, json.optString("city"))
            views.setTextViewText(R.id.hz_list_hijri, json.optString("hijriShort"))
            val names = intArrayOf(R.id.hz_list_name_0, R.id.hz_list_name_1, R.id.hz_list_name_2, R.id.hz_list_name_3, R.id.hz_list_name_4, R.id.hz_list_name_5)
            val arabic = intArrayOf(R.id.hz_list_ar_0, R.id.hz_list_ar_1, R.id.hz_list_ar_2, R.id.hz_list_ar_3, R.id.hz_list_ar_4, R.id.hz_list_ar_5)
            val times = intArrayOf(R.id.hz_list_time_0, R.id.hz_list_time_1, R.id.hz_list_time_2, R.id.hz_list_time_3, R.id.hz_list_time_4, R.id.hz_list_time_5)
            prayers(json).forEachIndexed { i, p ->
                val color = if (p.optBoolean("isNext")) colors.accent else colors.ink
                views.setTextViewText(names[i], p.optString("name"))
                views.setTextViewText(arabic[i], p.optString("arabic"))
                views.setTextViewText(times[i], p.optString("time"))
                views.setTextColor(names[i], color)
                views.setTextColor(times[i], color)
                views.setTextColor(arabic[i], colors.muted)
                views.setViewVisibility(arabic[i], if (width >= 180) View.VISIBLE else View.GONE)
                size(views, names[i], textSize(json, 11f, fit))
                size(views, times[i], textSize(json, 11f, fit))
                size(views, arabic[i], textSize(json, 9f, fit))
            }
        }
        manager.updateAppWidget(id, views)
    }

    fun updateBarWidget(context: Context, manager: AppWidgetManager, id: Int) {
        val views = RemoteViews(context.packageName, R.layout.horizon_bar)
        views.setOnClickPendingIntent(R.id.hz_bar_root, launchIntent(context))
        data(context)?.let { json ->
            val colors = palette(json)
            val width = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 300)
            val height = dimension(manager, id, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 60)
            val fit = minOf(width / 300f, height / 60f)
            views.setInt(R.id.hz_bar_root, "setBackgroundResource", colors.background)
            padding(context, views, R.id.hz_bar_root, if (height < 60) 4 else 6)
            val names = intArrayOf(R.id.hz_bar_name_0, R.id.hz_bar_name_1, R.id.hz_bar_name_2, R.id.hz_bar_name_3, R.id.hz_bar_name_4, R.id.hz_bar_name_5)
            val times = intArrayOf(R.id.hz_bar_time_0, R.id.hz_bar_time_1, R.id.hz_bar_time_2, R.id.hz_bar_time_3, R.id.hz_bar_time_4, R.id.hz_bar_time_5)
            prayers(json).forEachIndexed { i, p ->
                views.setTextViewText(names[i], p.optString("name"))
                views.setTextViewText(times[i], p.optString("time"))
                views.setTextColor(names[i], colors.muted)
                views.setTextColor(times[i], if (p.optBoolean("isNext")) colors.accent else colors.ink)
                size(views, names[i], textSize(json, 8f, fit))
                size(views, times[i], textSize(json, 11f, fit))
            }
        }
        manager.updateAppWidget(id, views)
    }
}
