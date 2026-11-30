package com.minar.app

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.os.SystemClock
import android.util.Log
import android.util.TypedValue
import android.widget.RemoteViews
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.AndroidRemoteViews
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.LinearProgressIndicator
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxHeight
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver
import org.json.JSONObject
import java.util.Calendar
import kotlin.math.cos
import kotlin.math.sin

private val ink = Color(0xFFF8FAFC)
private val secondary = Color(0xFF8392AC)
private val muted = Color(0xFF596882)

private data class Accent(val color: Long, val bright: Long, val pill: Int)
private val defaultAccent = Accent(0xFFF2CE7E, 0xFFF8DC96, R.drawable.widget_gold_pill)
private val LocalAccent = staticCompositionLocalOf { defaultAccent }

private fun accent(name: String) = when (name) {
    "emerald" -> Accent(0xFF4ADE80, 0xFF86EFAC, R.drawable.widget_accent_emerald)
    "white" -> Accent(0xFFFFFFFF, 0xFFF3F4F6, R.drawable.widget_accent_white)
    "blue" -> Accent(0xFF60A5FA, 0xFF93C5FD, R.drawable.widget_accent_blue)
    "rose" -> Accent(0xFFF472B6, 0xFFFBCFE8, R.drawable.widget_accent_rose)
    else -> defaultAccent
}

private data class Prayer(
    val id: String, val tr: String, val en: String, val ar: String,
    val time: String, val timestamp: Long
)

private data class WidgetData(
    val location: String,
    val hijri: String,
    val method: String,
    val nextLabel: String,
    val afterLabel: String,
    val refreshLabel: String,
    val today: List<Prayer>,
    val next: Prayer?,
    val previous: Prayer?,
    val after: Prayer?,
    val progress: Float,
    val dayProgress: Float,
    val theme: String,
    val accent: String,
    val dual: Boolean,
    val arabic: Boolean,
    val showHijri: Boolean,
    val showHeader: Boolean,
    val turkish: Boolean,
    val scale: Float
) {
    fun name(prayer: Prayer): String = if (turkish) prayer.tr else prayer.en
    fun otherName(prayer: Prayer): String = if (turkish) prayer.en else prayer.tr
}

private fun loadWidgetData(raw: String?, now: Long): WidgetData? {
    if (raw == null) return null
    try {
        val json = JSONObject(raw)
        val prefs = json.getJSONObject("prefs")
        val dayArray = json.getJSONArray("days")
        val calendar = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val startOfDay = calendar.timeInMillis
        calendar.add(Calendar.DAY_OF_MONTH, 1)
        val dayProgress = ((now - startOfDay).toFloat() /
            (calendar.timeInMillis - startOfDay)).coerceIn(0f, 1f)
        val all = mutableListOf<Prayer>()
        var today = emptyList<Prayer>()
        for (i in 0 until dayArray.length()) {
            val day = dayArray.getJSONObject(i)
            val array = day.getJSONArray("prayers")
            val prayers = (0 until array.length()).map { index ->
                val item = array.getJSONObject(index)
                Prayer(item.getString("id"), item.getString("tr"), item.getString("en"),
                    item.getString("ar"), item.getString("time"), item.getLong("timestamp"))
            }
            if (day.getLong("date") == startOfDay) today = prayers
            all.addAll(prayers)
        }
        all.sortBy { it.timestamp }
        val nextIndex = all.indexOfFirst { it.timestamp > now }
        val next = all.getOrNull(nextIndex)
        val previous = if (nextIndex > 0) all[nextIndex - 1] else null
        val after = if (nextIndex >= 0) all.getOrNull(nextIndex + 1) else null
        val progress = if (next != null && previous != null && next.timestamp > previous.timestamp) {
            ((now - previous.timestamp).toFloat() / (next.timestamp - previous.timestamp)).coerceIn(0f, 1f)
        } else 0f
        val currentDay = (0 until dayArray.length())
            .map { dayArray.getJSONObject(it) }
            .firstOrNull { it.getLong("date") == startOfDay }
        return WidgetData(
            json.optString("location"), currentDay?.optString("hijriDate") ?: "",
            json.optString("method"), json.optString("nextLabel"),
            json.optString("afterLabel"), json.optString("refreshLabel"),
            today, next, previous, after, progress, dayProgress,
            prefs.optString("theme", "navy"), prefs.optString("accent", "gold"),
            prefs.optBoolean("showDualLabels"),
            prefs.optBoolean("showArabic", true), prefs.optBoolean("showHijri", true),
            prefs.optBoolean("showHeader", true), prefs.optBoolean("useTurkish"),
            when (prefs.optString("textSize")) {
                "large" -> 1.1f; "xlarge" -> 1.2f; "huge" -> 1.4f; "maximum" -> 1.6f; else -> 1f
            }
        )
    } catch (error: Exception) {
        Log.e("MinarWidgets", "Invalid widget data", error)
        return null
    }
}

private fun background(theme: String) = when (theme) {
    "amoled" -> R.drawable.widget_amoled
    "glass" -> R.drawable.widget_glass
    "emerald" -> R.drawable.widget_emerald
    "royal" -> R.drawable.widget_royal
    "burgundy" -> R.drawable.widget_burgundy
    "slate" -> R.drawable.widget_slate
    "teal" -> R.drawable.widget_teal
    "pixel" -> R.drawable.widget_pixel
    else -> R.drawable.widget_navy
}

private fun arcBitmap(progress: Float, accent: Accent): Bitmap {
    val bitmap = Bitmap.createBitmap(256, 256, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 12f
        strokeCap = Paint.Cap.ROUND
        color = (accent.color.toInt() and 0x00FFFFFF) or 0x30000000
    }
    canvas.drawArc(22f, 22f, 234f, 234f, 135f, 270f, false, paint)
    paint.color = accent.color.toInt()
    canvas.drawArc(22f, 22f, 234f, 234f, 135f, 270f * progress, false, paint)
    val angle = Math.toRadians((135f + 270f * progress).toDouble())
    val x = 128f + 106f * cos(angle).toFloat()
    val y = 128f + 106f * sin(angle).toFloat()
    paint.style = Paint.Style.FILL
    paint.color = (accent.color.toInt() and 0x00FFFFFF) or 0x37000000
    canvas.drawCircle(x, y, 14f, paint)
    paint.color = accent.bright.toInt()
    canvas.drawCircle(x, y, 6f, paint)
    return bitmap
}

private fun fitSize(context: Context, text: String, preferred: Float, width: Float,
                    bold: Boolean = false, currentFontScale: Boolean = false): Float {
    val metrics = context.resources.displayMetrics
    val paint = Paint().apply {
        typeface = if (bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
    }
    val allowance = if (currentFontScale) 1f
        else (1.8f / context.resources.configuration.fontScale).coerceAtLeast(1f)
    var size = preferred
    while (size > 6f) {
        paint.textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, size, metrics) * allowance
        if (paint.measureText(text) <= width.coerceAtLeast(0f) * metrics.density) break
        size -= 0.5f
    }
    return size
}

@Composable
private fun Label(text: String, size: Float, color: Color = ink, bold: Boolean = false,
                  maxLines: Int = 1, modifier: GlanceModifier = GlanceModifier,
                  align: TextAlign = TextAlign.Start) {
    Text(text, modifier = modifier, maxLines = maxLines,
        style = TextStyle(color = ColorProvider(color), fontSize = size.sp,
            fontWeight = if (bold) FontWeight.Bold else FontWeight.Normal, textAlign = align))
}

@Composable
private fun Countdown(context: Context, target: Long, size: Float = 12f, compact: Boolean = false) {
    val accent = LocalAccent.current
    val views = RemoteViews(context.packageName, R.layout.widget_countdown).apply {
        setTextViewTextSize(R.id.widget_countdown, TypedValue.COMPLEX_UNIT_SP, size)
        setTextColor(R.id.widget_countdown, accent.color.toInt())
        setChronometer(R.id.widget_countdown,
            SystemClock.elapsedRealtime() + target - System.currentTimeMillis(), null, true)
        setChronometerCountDown(R.id.widget_countdown, true)
    }
    AndroidRemoteViews(views, modifier = GlanceModifier.background(ImageProvider(accent.pill))
        .padding(horizontal = if (compact) 4.dp else 8.dp, vertical = 4.dp))
}

@Composable
private fun Progress(value: Float) {
    val gold = Color(LocalAccent.current.color)
    LinearProgressIndicator(value, GlanceModifier.fillMaxWidth().height(3.dp),
        ColorProvider(gold), ColorProvider(Color(0x332D3952)))
}

@Composable
private fun Header(data: WidgetData) {
    if (data.showHeader) {
        Row(verticalAlignment = Alignment.Vertical.CenterVertically) {
            Image(ImageProvider(R.mipmap.ic_launcher), "Minar", GlanceModifier.size(14.dp))
            Spacer(GlanceModifier.width(4.dp))
            Label(data.location, 10f * data.scale, secondary)
        }
        if (data.showHijri && data.hijri.isNotEmpty()) Label(data.hijri, 9f * data.scale, muted)
    }
}

@Composable
private fun Hero(context: Context, data: WidgetData, width: Float, height: Float) {
    val gold = Color(LocalAccent.current.color)
    val bright = Color(LocalAccent.current.bright)
    val prayer = data.next ?: return
    Column(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        if (width >= 290 && height >= 150) Header(data)
        val header = "●  ${data.nextLabel}"
        Label(header, fitSize(context, header, 10f * data.scale, width - 32f, true), gold, true)
        Spacer(GlanceModifier.height(4.dp))
        Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
            Column(GlanceModifier.defaultWeight()) {
                Label(data.name(prayer), 20f * data.scale, ink, true)
                if (width >= 225 && data.dual) Label(data.otherName(prayer), 10f * data.scale, secondary)
            }
            if (width >= 225) {
                Column(horizontalAlignment = Alignment.Horizontal.End) {
                    if (data.arabic && width >= 225) Label(prayer.ar, 14f * data.scale, gold)
                    Label(prayer.time, 24f * data.scale, bright, true)
                }
            }
        }
        if (width < 225) Label(prayer.time, 25f * data.scale, bright, true)
        Spacer(GlanceModifier.height(5.dp))
        Countdown(context, prayer.timestamp, 11f * data.scale)
        if (width >= 290 && height >= 150 && data.after != null) {
            Label("${data.afterLabel}: ${data.name(data.after)}  ${data.after.time}", 10f * data.scale, secondary)
        }
        Spacer(GlanceModifier.defaultWeight())
        Progress(data.progress)
    }
}

@Composable
private fun Timeline(context: Context, data: WidgetData, width: Float, height: Float) {
    val accent = LocalAccent.current
    val gold = Color(accent.color)
    val bright = Color(accent.bright)
    val grid = data.scale > 1.2f && height >= 125
    val showHeader = height >= 125 && (!grid || height >= 260)
    val fontScale = context.resources.configuration.fontScale
    val availableHeight = height - (if (height < 100 || width < 180) 16f else 28f) -
        if (showHeader) 48f else 0f
    val textScale = if (grid) minOf(data.scale,
        ((availableHeight / 2f - 2f) / (25f * fontScale)).coerceAtLeast(.6f))
    else minOf(data.scale,
        ((availableHeight - 6f - 9f * fontScale) / (25f * fontScale)).coerceAtLeast(.6f))
    val current = data.today.firstOrNull { it.timestamp == data.previous?.timestamp }
        ?: data.today.firstOrNull { it.timestamp == data.next?.timestamp }
    Column(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        if (showHeader) {
            Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                Column(GlanceModifier.defaultWeight()) { Header(data) }
                data.next?.let { Countdown(context, it.timestamp, 10f * data.scale) }
            }
            Spacer(GlanceModifier.height(6.dp))
        }
        val groups = if (grid) data.today.take(6).chunked(3) else listOf(data.today.take(6))
        for (group in groups) {
            Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                for (p in group) {
                    val active = p.timestamp == current?.timestamp
                    Column(
                        GlanceModifier.defaultWeight().then(
                            if (active) GlanceModifier.background(ImageProvider(accent.pill))
                            else GlanceModifier
                        ).padding(vertical = if (grid) 1.dp else 3.dp),
                        horizontalAlignment = Alignment.Horizontal.CenterHorizontally
                    ) {
                        if (!grid) Label(if (active) "●" else " ", 7f, gold)
                        val columnWidth = (width - if (height < 100 || width < 180) 16f else 28f) / group.size - 6f
                        Label(data.name(p), fitSize(context, data.name(p), 9f * textScale, columnWidth,
                            currentFontScale = true),
                            if (active) gold else secondary,
                            align = TextAlign.Center)
                        if (!grid && width >= 390 && data.dual) {
                            Label(data.otherName(p), fitSize(context, data.otherName(p), 8f * data.scale, columnWidth),
                                muted, align = TextAlign.Center)
                        }
                        Label(p.time, fitSize(context, p.time, 11f * textScale, columnWidth, true,
                            currentFontScale = true),
                            if (active) bright else ink, true,
                            align = TextAlign.Center)
                    }
                }
            }
        }
        if (showHeader) {
            Spacer(GlanceModifier.height(6.dp))
            Progress(data.dayProgress)
        }
    }
}

@Composable
private fun ScheduleRows(data: WidgetData, dense: Boolean) {
    val gold = Color(LocalAccent.current.color)
    val accent = LocalAccent.current
    val current = data.today.firstOrNull { it.timestamp == data.previous?.timestamp }
        ?: data.today.firstOrNull { it.timestamp == data.next?.timestamp }
    Column(GlanceModifier.fillMaxWidth()) {
        for ((index, p) in data.today.take(6).withIndex()) {
            val active = p.timestamp == current?.timestamp
            Row(GlanceModifier.fillMaxWidth().then(
                if (active) GlanceModifier.background(ImageProvider(accent.pill)) else GlanceModifier
            ).padding(vertical = if (dense) 1.dp else 3.dp),
                verticalAlignment = Alignment.Vertical.CenterVertically) {
                Label(data.name(p), (if (dense) 10f else 12f) * data.scale,
                    if (active) gold else ink, active, modifier = GlanceModifier.defaultWeight())
                if (!dense && data.arabic) Label(p.ar, 11f * data.scale, secondary)
                Spacer(GlanceModifier.width(6.dp))
                Label(p.time, (if (dense) 10f else 12f) * data.scale, if (active) gold else ink, active)
            }
            if (!dense && index < data.today.take(6).lastIndex) {
                Spacer(GlanceModifier.fillMaxWidth().height(1.dp).background(ColorProvider(Color(0x20FFFFFF))))
            }
        }
    }
}

@Composable
private fun Dashboard(context: Context, data: WidgetData, width: Float, height: Float) {
    val gold = Color(LocalAccent.current.color)
    val bright = Color(LocalAccent.current.bright)
    val next = data.next ?: return
    if (height < 225 || (data.scale > 1.2f && height < 400)) {
        val compactData = if (data.scale > 1.2f) {
            data.copy(scale = minOf(data.scale,
                (((height - 28f) / 6f - 2f) / (12f * context.resources.configuration.fontScale))
                    .coerceAtLeast(.6f)))
        } else data
        Row(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
            Column(GlanceModifier.defaultWeight().fillMaxHeight().padding(end = 8.dp),
                verticalAlignment = Alignment.Vertical.CenterVertically) {
                val columnWidth = (width - 44f) / 2f
                Label(data.nextLabel, fitSize(context, data.nextLabel, 9f * compactData.scale, columnWidth, true,
                    currentFontScale = true), gold, true)
                Label(data.name(next), fitSize(context, data.name(next), 17f * compactData.scale, columnWidth, true,
                    currentFontScale = true), ink, true)
                Label(next.time, fitSize(context, next.time, 24f * compactData.scale, columnWidth, true,
                    currentFontScale = true), bright, true)
                Countdown(context, next.timestamp, 10f * compactData.scale)
            }
            Column(GlanceModifier.defaultWeight()) { ScheduleRows(compactData, true) }
        }
    } else {
        Column(GlanceModifier.fillMaxSize()) {
            if (height >= 315) Header(data)
            Column(GlanceModifier.fillMaxWidth().background(ImageProvider(
                when (data.theme) {
                    "amoled" -> R.drawable.widget_inner_amoled
                    "pixel" -> R.drawable.widget_inner_pixel
                    else -> R.drawable.widget_inner
                }
            )).padding(8.dp)) {
                Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                    Column(GlanceModifier.defaultWeight()) {
                        Label(data.nextLabel, 9f * data.scale, gold, true)
                        Label(data.name(next), 18f * data.scale, ink, true)
                    }
                    Label(next.time, 23f * data.scale, bright, true)
                }
                Countdown(context, next.timestamp, 10f * data.scale)
                Progress(data.progress)
            }
            Spacer(GlanceModifier.height(5.dp))
            ScheduleRows(data, height < 315)
            if (height >= 315) {
                Spacer(GlanceModifier.defaultWeight())
                Label(data.method, 9f * data.scale, muted)
            }
        }
    }
}

@Composable
private fun Arc(context: Context, data: WidgetData, width: Float, height: Float) {
    val accent = LocalAccent.current
    val gold = Color(accent.color)
    val bright = Color(accent.bright)
    val next = data.next ?: return
    Row(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        val arcSize = minOf(if (width >= 280) width * .46f else width - 20, height - 20, 150f).coerceAtLeast(64f)
        Box(GlanceModifier.size(arcSize.dp), contentAlignment = Alignment.Center) {
            Image(ImageProvider(arcBitmap(data.progress, accent)), null, GlanceModifier.fillMaxSize())
            Column(horizontalAlignment = Alignment.Horizontal.CenterHorizontally,
                verticalAlignment = Alignment.Vertical.CenterVertically) {
                Label(data.name(next), 12f * data.scale, ink, true, align = TextAlign.Center)
                Label(next.time, 23f * data.scale, bright, true, align = TextAlign.Center)
                Countdown(context, next.timestamp, 9f * data.scale)
            }
        }
        if (width >= 280) {
            Spacer(GlanceModifier.width(8.dp))
            Column(GlanceModifier.defaultWeight()) {
                Header(data)
                if (data.arabic) Label(next.ar, 16f * data.scale, gold)
                data.previous?.let { Label(data.name(it) + "  " + it.time, 10f * data.scale, secondary) }
                Label(data.name(next) + "  " + next.time, 11f * data.scale, gold, true)
                data.after?.let { Label(data.name(it) + "  " + it.time, 10f * data.scale, secondary) }
            }
        }
    }
}

@Composable
private fun Pill(context: Context, data: WidgetData, width: Float, height: Float) {
    val gold = Color(LocalAccent.current.color)
    val bright = Color(LocalAccent.current.bright)
    val next = data.next ?: return
    Column(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
            Image(ImageProvider(R.mipmap.ic_launcher), "Minar", GlanceModifier.size(20.dp))
            Spacer(GlanceModifier.width(5.dp))
            Column(GlanceModifier.defaultWeight()) {
                if (width < 235) {
                    Label(data.name(next), 10f * data.scale, ink, true)
                    Label(next.time, 14f * data.scale, bright, true)
                } else {
                    Label("${data.name(next)}  ${next.time}", 14f * data.scale, bright, true)
                }
            }
            if (width >= 235 && data.arabic) Label(next.ar, 13f * data.scale, gold)
            Spacer(GlanceModifier.width(5.dp))
            Countdown(context, next.timestamp, 9f * data.scale, compact = true)
            if (width >= 310 && data.after != null) {
                Spacer(GlanceModifier.width(6.dp))
                Column {
                    Label("${data.afterLabel}:", 8f * data.scale, muted)
                    Label(data.name(data.after), 9f * data.scale, secondary)
                }
            }
        }
        if (width >= 235 && height >= 70) {
            if (data.showHeader) {
                Label(data.location, 9f * data.scale, secondary)
                if (data.showHijri && data.hijri.isNotEmpty()) {
                    Label(data.hijri, 9f * data.scale, secondary)
                }
            }
            Spacer(GlanceModifier.height(5.dp))
            Progress(data.progress)
        }
    }
}

abstract class MinarWidget(private val kind: Int) : GlanceAppWidget() {
    override val sizeMode = SizeMode.Exact
    override val stateDefinition = HomeWidgetGlanceStateDefinition()

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        provideContent {
            val state = currentState<HomeWidgetGlanceState>()
            val data = loadWidgetData(state.preferences.getString("minar_widget_data", null), System.currentTimeMillis())
            val size = LocalSize.current
            val width = size.width.value
            val height = size.height.value
            CompositionLocalProvider(LocalAccent provides accent(data?.accent ?: "gold")) {
            Box(GlanceModifier.fillMaxSize()
                .background(ImageProvider(background(data?.theme ?: "navy")))
                .clickable(actionStartActivity(Intent(context, MainActivity::class.java)))
                .padding(if (height < 100 || width < 180) 8.dp else 14.dp)) {
                if (data == null || data.next == null || data.today.isEmpty()) {
                    Label(data?.refreshLabel ?: "Open Minar to update prayer times", 12f, secondary, maxLines = 2)
                } else {
                    when (kind) {
                        0 -> Hero(context, data, width, height)
                        1 -> Timeline(context, data, width, height)
                        2 -> Dashboard(context, data, width, height)
                        3 -> Arc(context, data, width, height)
                        else -> Pill(context, data, width, height)
                    }
                }
                }
            }
        }
    }
}

class HeroWidget : MinarWidget(0)
class TimelineWidget : MinarWidget(1)
class DashboardWidget : MinarWidget(2)
class ArcWidget : MinarWidget(3)
class PillWidget : MinarWidget(4)

class HeroWidgetReceiver : HomeWidgetGlanceWidgetReceiver<HeroWidget>() { override val glanceAppWidget = HeroWidget() }
class TimelineWidgetReceiver : HomeWidgetGlanceWidgetReceiver<TimelineWidget>() { override val glanceAppWidget = TimelineWidget() }
class DashboardWidgetReceiver : HomeWidgetGlanceWidgetReceiver<DashboardWidget>() { override val glanceAppWidget = DashboardWidget() }
class ArcWidgetReceiver : HomeWidgetGlanceWidgetReceiver<ArcWidget>() { override val glanceAppWidget = ArcWidget() }
class PillWidgetReceiver : HomeWidgetGlanceWidgetReceiver<PillWidget>() { override val glanceAppWidget = PillWidget() }
