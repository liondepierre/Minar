package com.minar.app

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.SystemClock
import android.util.Log
import android.util.LruCache
import android.util.TypedValue
import android.widget.RemoteViews
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.AndroidRemoteViews
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.ContentScale
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxHeight
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontFamily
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

private data class Palette(
    val ink: Color,
    val secondary: Color,
    val muted: Color,
    val divider: Color,
    val accent: Color,
    val bright: Color,
    val accentArgb: Int,
    val brightArgb: Int,
    val trackArgb: Int,
    val pill: Int,
    val innerCard: Int,
)

private val defaultPalette = Palette(
    ink = Color(0xFFF8FAFC),
    secondary = Color(0xFF94A3B8),
    muted = Color(0xFF5D6E8A),
    divider = Color(0x1FFFFFFF),
    accent = Color(0xFFEBC878),
    bright = Color(0xFFF9E2A8),
    accentArgb = 0xFFEBC878.toInt(),
    brightArgb = 0xFFF9E2A8.toInt(),
    trackArgb = 0x3094A3B8,
    pill = R.drawable.widget_gold_pill,
    innerCard = R.drawable.widget_inner,
)

private val LocalPalette = staticCompositionLocalOf { defaultPalette }
private val LocalWidgetFont = staticCompositionLocalOf { "sans" }

private fun resolveGlanceFont(font: String): FontFamily = when (font) {
    "serif" -> FontFamily.Serif
    "monospace" -> FontFamily.Monospace
    else -> FontFamily.SansSerif
}

private fun resolveTypeface(font: String, bold: Boolean): Typeface {
    val base = when (font) {
        "serif" -> Typeface.SERIF
        "monospace" -> Typeface.MONOSPACE
        else -> Typeface.DEFAULT
    }
    return if (bold) Typeface.create(base, Typeface.BOLD) else base
}

private fun resolvePalette(theme: String, accentName: String): Palette {
    val isTransparent = theme == "transparent"
    val (accentArgb, brightArgb, pill) = when (accentName) {
        "emerald" -> Triple(0xFF4ADE80.toInt(), 0xFF86EFAC.toInt(), R.drawable.widget_accent_emerald)
        "white" -> Triple(0xFFFFFFFF.toInt(), 0xFFF1F5F9.toInt(), R.drawable.widget_accent_white)
        "blue" -> Triple(0xFF60A5FA.toInt(), 0xFF93C5FD.toInt(), R.drawable.widget_accent_blue)
        "rose" -> Triple(0xFFF472B6.toInt(), 0xFFFBCFE8.toInt(), R.drawable.widget_accent_rose)
        else -> Triple(0xFFEBC878.toInt(), 0xFFF9E2A8.toInt(), R.drawable.widget_gold_pill)
    }

    val innerCard = when (theme) {
        "transparent" -> R.drawable.widget_inner_transparent
        "amoled" -> R.drawable.widget_inner_amoled
        "pixel" -> R.drawable.widget_inner_pixel
        else -> R.drawable.widget_inner
    }

    return if (isTransparent) {
        Palette(
            ink = Color(0xFFFFFFFF),
            secondary = Color(0xFFE2E8F0),
            muted = Color(0xB3CBD5E1),
            divider = Color(0x33FFFFFF),
            accent = Color(accentArgb),
            bright = Color(brightArgb),
            accentArgb = accentArgb,
            brightArgb = brightArgb,
            trackArgb = 0x45FFFFFF,
            pill = pill,
            innerCard = innerCard,
        )
    } else {
        Palette(
            ink = Color(0xFFF8FAFC),
            secondary = Color(0xFF94A3B8),
            muted = Color(0xFF5D6E8A),
            divider = Color(0x1FFFFFFF),
            accent = Color(accentArgb),
            bright = Color(brightArgb),
            accentArgb = accentArgb,
            brightArgb = brightArgb,
            trackArgb = 0x3094A3B8,
            pill = pill,
            innerCard = innerCard,
        )
    }
}

private data class Prayer(
    val id: String, val tr: String, val en: String, val ar: String,
    val time: String, val timestamp: Long
)

private data class WidgetData(
    val now: Long,
    val location: String,
    val hijri: String,
    val method: String,
    val nextLabel: String,
    val afterLabel: String,
    val refreshLabel: String,
    val displayDay: List<Prayer>,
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
    val scale: Float,
    val font: String = "sans"
) {
    fun name(prayer: Prayer): String = if (turkish) prayer.tr else prayer.en
    fun otherName(prayer: Prayer): String = if (turkish) prayer.en else prayer.tr
}

private data class ParsedDayEntry(
    val dateMs: Long,
    val year: Int,
    val month: Int,
    val dayOfMonth: Int,
    val hijriDate: String,
    val prayers: List<Prayer>,
)

private data class ParsedWidgetPayload(
    val location: String,
    val method: String,
    val nextLabel: String,
    val afterLabel: String,
    val refreshLabel: String,
    val days: List<ParsedDayEntry>,
    val allPrayers: List<Prayer>,
    val theme: String,
    val accent: String,
    val dual: Boolean,
    val arabic: Boolean,
    val showHijri: Boolean,
    val showHeader: Boolean,
    val turkish: Boolean,
    val scale: Float,
    val font: String,
)

private fun parseWidgetPayload(raw: String?): ParsedWidgetPayload? {
    if (raw == null) return null
    return try {
        val json = JSONObject(raw)
        val prefs = json.getJSONObject("prefs")
        val dayArray = json.getJSONArray("days")
        val calendar = Calendar.getInstance()
        val all = mutableListOf<Prayer>()
        val parsedDays = mutableListOf<ParsedDayEntry>()
        for (i in 0 until dayArray.length()) {
            val day = dayArray.getJSONObject(i)
            val array = day.getJSONArray("prayers")
            val prayers = (0 until array.length()).map { index ->
                val item = array.getJSONObject(index)
                Prayer(
                    item.getString("id"), item.getString("tr"), item.getString("en"),
                    item.getString("ar"), item.getString("time"), item.getLong("timestamp")
                )
            }
            val dayDate = day.getLong("date")
            calendar.timeInMillis = dayDate
            parsedDays.add(
                ParsedDayEntry(
                    dateMs = dayDate,
                    year = calendar.get(Calendar.YEAR),
                    month = calendar.get(Calendar.MONTH),
                    dayOfMonth = calendar.get(Calendar.DAY_OF_MONTH),
                    hijriDate = day.optString("hijriDate"),
                    prayers = prayers,
                )
            )
            all.addAll(prayers)
        }
        all.sortBy { it.timestamp }
        ParsedWidgetPayload(
            location = json.optString("location"),
            method = json.optString("method"),
            nextLabel = json.optString("nextLabel"),
            afterLabel = json.optString("afterLabel"),
            refreshLabel = json.optString("refreshLabel"),
            days = parsedDays,
            allPrayers = all,
            theme = prefs.optString("theme", "navy"),
            accent = prefs.optString("accent", "gold"),
            dual = prefs.optBoolean("showDualLabels"),
            arabic = prefs.optBoolean("showArabic", true),
            showHijri = prefs.optBoolean("showHijri", true),
            showHeader = prefs.optBoolean("showHeader", true),
            turkish = prefs.optBoolean("useTurkish"),
            scale = when (prefs.optString("textSize")) {
                "large" -> 1.1f; "xlarge" -> 1.2f; "huge" -> 1.4f; "maximum" -> 1.6f; else -> 1f
            },
            font = when (prefs.optString("font", "sans")) {
                "serif" -> "serif"
                "monospace" -> "monospace"
                else -> "sans"
            },
        )
    } catch (error: Exception) {
        Log.e("MinarWidgets", "Invalid widget data", error)
        null
    }
}

private fun resolveWidgetData(payload: ParsedWidgetPayload?, now: Long): WidgetData? {
    if (payload == null) return null
    val calendar = Calendar.getInstance().apply {
        timeInMillis = now
        set(Calendar.HOUR_OF_DAY, 0)
        set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
    }
    val todayYear = calendar.get(Calendar.YEAR)
    val todayMonth = calendar.get(Calendar.MONTH)
    val todayDay = calendar.get(Calendar.DAY_OF_MONTH)
    val startOfDay = calendar.timeInMillis
    calendar.add(Calendar.DAY_OF_MONTH, 1)
    val dayProgress = ((now - startOfDay).toFloat() /
        (calendar.timeInMillis - startOfDay)).coerceIn(0f, 1f)
    val currentDay = payload.days.firstOrNull {
        it.year == todayYear && it.month == todayMonth && it.dayOfMonth == todayDay
    }
    val today = currentDay?.prayers ?: emptyList()
    val all = payload.allPrayers
    val nextIndex = all.indexOfFirst { it.timestamp > now }
    val next = all.getOrNull(nextIndex)
    val previous = if (nextIndex > 0) all[nextIndex - 1] else null
    val after = if (nextIndex >= 0) all.getOrNull(nextIndex + 1) else null
    val displayDay = payload.days.firstOrNull { day ->
        day.prayers.any { it.timestamp == next?.timestamp }
    }?.prayers ?: today
    val progress = if (next != null && previous != null && next.timestamp > previous.timestamp) {
        ((now - previous.timestamp).toFloat() / (next.timestamp - previous.timestamp)).coerceIn(0f, 1f)
    } else 0f
    return WidgetData(
        now = now,
        location = payload.location,
        hijri = currentDay?.hijriDate ?: "",
        method = payload.method,
        nextLabel = payload.nextLabel,
        afterLabel = payload.afterLabel,
        refreshLabel = payload.refreshLabel,
        displayDay = displayDay,
        next = next,
        previous = previous,
        after = after,
        progress = progress,
        dayProgress = dayProgress,
        theme = payload.theme,
        accent = payload.accent,
        dual = payload.dual,
        arabic = payload.arabic,
        showHijri = payload.showHijri,
        showHeader = payload.showHeader,
        turkish = payload.turkish,
        scale = payload.scale,
        font = payload.font,
    )
}

private fun background(theme: String) = when (theme) {
    "amoled" -> R.drawable.widget_amoled
    "glass" -> R.drawable.widget_glass
    "transparent" -> R.drawable.widget_transparent
    "emerald" -> R.drawable.widget_emerald
    "royal" -> R.drawable.widget_royal
    "burgundy" -> R.drawable.widget_burgundy
    "slate" -> R.drawable.widget_slate
    "teal" -> R.drawable.widget_teal
    "pixel" -> R.drawable.widget_pixel
    else -> R.drawable.widget_navy
}

private fun progressBitmap(progress: Float, palette: Palette): Bitmap {
    val width = 720
    val height = 12
    val radius = height / 2f
    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = palette.trackArgb }
    canvas.drawRoundRect(RectF(0f, 0f, width.toFloat(), height.toFloat()), radius, radius, trackPaint)
    val clamped = progress.coerceIn(0f, 1f)
    if (clamped > 0f) {
        val fillWidth = (clamped * width).coerceAtLeast(height.toFloat())
        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, fillWidth, 0f,
                palette.accentArgb, palette.brightArgb, Shader.TileMode.CLAMP
            )
        }
        canvas.drawRoundRect(RectF(0f, 0f, fillWidth, height.toFloat()), radius, radius, fillPaint)
    }
    return bitmap
}

private val arcBitmapCache = LruCache<String, Bitmap>(8)

private val fitSizePaint: ThreadLocal<Paint> = ThreadLocal.withInitial { Paint() }

private fun arcBitmap(progress: Float, palette: Palette): Bitmap {
    val clamped = progress.coerceIn(0f, 1f)
    val progressPct = (clamped * 100f).toInt()
    val cacheKey = "$progressPct|${palette.accentArgb}|${palette.brightArgb}|${palette.trackArgb}"
    arcBitmapCache.get(cacheKey)?.let { return it }

    val size = 256
    val center = size / 2f
    val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val inset = 22f
    val oval = RectF(inset, inset, size - inset, size - inset)
    val radius = (size - inset * 2f) / 2f

    // Subtle outer astronomical orbital hairline
    val haloPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 1.25f
        color = (palette.accentArgb and 0x00FFFFFF) or 0x24000000
    }
    canvas.drawArc(RectF(11f, 11f, size - 11f, size - 11f), 135f, 270f, false, haloPaint)

    // Track arc
    val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 9f
        strokeCap = Paint.Cap.ROUND
        color = palette.trackArgb
    }
    canvas.drawArc(oval, 135f, 270f, false, trackPaint)

    // Subtle celestial ticks at start, zenith, and end
    val tickPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
        color = (palette.accentArgb and 0x00FFFFFF) or 0x45000000
    }
    for (deg in listOf(135.0, 270.0, 405.0)) {
        val rad = Math.toRadians(deg)
        canvas.drawCircle(
            center + (radius + 11f) * cos(rad).toFloat(),
            center + (radius + 11f) * sin(rad).toFloat(),
            2.25f,
            tickPaint
        )
    }

    // Smooth gradient progress arc
    val sweep = 270f * (progressPct / 100f)
    val progressPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 9f
        strokeCap = Paint.Cap.ROUND
        shader = LinearGradient(
            inset, size - inset, size - inset, inset,
            palette.accentArgb, palette.brightArgb, Shader.TileMode.CLAMP
        )
    }
    if (sweep > 0.5f) {
        canvas.drawArc(oval, 135f, sweep, false, progressPaint)
    }

    // Radiant celestial orb at progress tip
    val angle = Math.toRadians((135f + sweep).toDouble())
    val x = center + radius * cos(angle).toFloat()
    val y = center + radius * sin(angle).toFloat()
    val orbPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    orbPaint.color = (palette.accentArgb and 0x00FFFFFF) or 0x33000000
    canvas.drawCircle(x, y, 13f, orbPaint)
    orbPaint.color = (palette.brightArgb and 0x00FFFFFF) or 0x66000000
    canvas.drawCircle(x, y, 8f, orbPaint)
    orbPaint.color = palette.brightArgb
    canvas.drawCircle(x, y, 4.5f, orbPaint)

    arcBitmapCache.put(cacheKey, bitmap)
    return bitmap
}

private fun fitSize(context: Context, text: String, preferred: Float, width: Float,
                    bold: Boolean = false, currentFontScale: Boolean = false,
                    font: String = "sans"): Float {
    val metrics = context.resources.displayMetrics
    val paint = fitSizePaint.get() ?: Paint()
    paint.typeface = resolveTypeface(font, bold)
    val allowance = if (currentFontScale) 1f
        else (1.8f / context.resources.configuration.fontScale).coerceAtLeast(1f)
    val maxWidthPx = width.coerceAtLeast(0f) * metrics.density
    return binarySearchFitSize(preferred, maxWidthPx) { size ->
        paint.textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, size, metrics) * allowance
        paint.measureText(text)
    }
}

@Composable
private fun Label(text: String, size: Float, color: Color = LocalPalette.current.ink, bold: Boolean = false,
                  maxLines: Int = 1, modifier: GlanceModifier = GlanceModifier,
                  align: TextAlign = TextAlign.Start) {
    Text(text, modifier = modifier, maxLines = maxLines,
        style = TextStyle(color = ColorProvider(color), fontSize = size.sp,
            fontFamily = resolveGlanceFont(LocalWidgetFont.current),
            fontWeight = if (bold) FontWeight.Bold else FontWeight.Normal, textAlign = align))
}

@Composable
private fun CrescentMark(sizeDp: Float = 14f, color: Color = LocalPalette.current.accent) {
    Image(
        provider = ImageProvider(R.drawable.ic_notif_minar),
        contentDescription = "Minar",
        modifier = GlanceModifier.size(sizeDp.dp),
        colorFilter = ColorFilter.tint(ColorProvider(color))
    )
}

@Composable
private fun Countdown(context: Context, target: Long, size: Float = 11.5f,
                      compact: Boolean = false, framed: Boolean = true) {
    val palette = LocalPalette.current
    val layout = when (LocalWidgetFont.current) {
        "serif" -> R.layout.widget_countdown_serif
        "monospace" -> R.layout.widget_countdown_mono
        else -> R.layout.widget_countdown
    }
    val views = RemoteViews(context.packageName, layout).apply {
        setTextViewTextSize(R.id.widget_countdown, TypedValue.COMPLEX_UNIT_SP, size)
        setTextColor(R.id.widget_countdown, palette.accentArgb)
        setChronometer(R.id.widget_countdown,
            SystemClock.elapsedRealtime() + target - System.currentTimeMillis(), null, true)
        setChronometerCountDown(R.id.widget_countdown, true)
    }
    val mod = if (framed) {
        GlanceModifier.background(ImageProvider(palette.pill))
            .padding(horizontal = if (compact) 7.dp else 10.dp, vertical = if (compact) 3.dp else 4.dp)
    } else {
        GlanceModifier
    }
    AndroidRemoteViews(views, modifier = mod)
}

@Composable
private fun Progress(value: Float) {
    val palette = LocalPalette.current
    Image(
        provider = ImageProvider(progressBitmap(value, palette)),
        contentDescription = null,
        contentScale = ContentScale.FillBounds,
        modifier = GlanceModifier.fillMaxWidth().height(3.5.dp)
    )
}

@Composable
private fun Header(data: WidgetData, showCrescent: Boolean = true, compact: Boolean = false) {
    val palette = LocalPalette.current
    if (data.showHeader) {
        Row(verticalAlignment = Alignment.Vertical.CenterVertically) {
            if (showCrescent) {
                CrescentMark(if (compact) 11f else 13f, palette.accent)
                Spacer(GlanceModifier.width(if (compact) 4.dp else 5.dp))
            }
            Label(
                data.location,
                (if (compact) 9f else 10f) * data.scale,
                palette.secondary
            )
        }
    }
    if (data.showHijri && data.hijri.isNotEmpty()) {
        Label(
            data.hijri,
            (if (compact) 8f else 9f) * data.scale,
            palette.muted
        )
    }
}

@Composable
private fun Hero(context: Context, data: WidgetData, width: Float, height: Float) {
    val palette = LocalPalette.current
    val prayer = data.next ?: return
    val wide = width >= 225
    val tall = height >= 145
    Column(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
            CrescentMark(13f, palette.accent)
            Spacer(GlanceModifier.width(5.dp))
            Label(
                data.nextLabel.uppercase(),
                fitSize(context, data.nextLabel.uppercase(), 9.5f * data.scale, width - 48f, true, font = data.font),
                palette.accent,
                true,
                modifier = GlanceModifier.defaultWeight()
            )
            if (data.arabic && width >= 170) {
                Label(prayer.ar, (if (wide) 13.5f else 11.5f) * data.scale, palette.accent)
            }
        }
        if ((data.showHeader || (data.showHijri && data.hijri.isNotEmpty())) && width >= 170) {
            Spacer(GlanceModifier.height(2.dp))
            val meta = when {
                data.showHeader && data.showHijri && data.hijri.isNotEmpty() -> "${data.location} · ${data.hijri}"
                data.showHeader -> data.location
                else -> data.hijri
            }
            Label(meta, 9f * data.scale, palette.muted)
        }
        Spacer(GlanceModifier.height(if (tall) 6.dp else 3.dp))
        if (wide) {
            Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                Column(GlanceModifier.defaultWeight()) {
                    Label(data.name(prayer), 21f * data.scale, palette.ink, true)
                    if (data.dual && data.name(prayer) != data.otherName(prayer)) {
                        Label(data.otherName(prayer), 10.5f * data.scale, palette.secondary)
                    }
                }
                Label(prayer.time, 27f * data.scale, palette.bright, true)
            }
        } else {
            Label(data.name(prayer), fitSize(context, data.name(prayer), 19f * data.scale, width - 28f, true, font = data.font), palette.ink, true)
            if (data.dual && data.name(prayer) != data.otherName(prayer)) {
                Label(data.otherName(prayer), 10f * data.scale, palette.secondary)
            }
            Label(prayer.time, fitSize(context, prayer.time, 26f * data.scale, width - 28f, true, font = data.font), palette.bright, true)
        }
        Spacer(GlanceModifier.height(if (tall) 8.dp else 5.dp))
        Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
            Countdown(context, prayer.timestamp, 11f * data.scale, compact = !wide)
            if (width >= 265 && data.after != null) {
                Spacer(GlanceModifier.defaultWeight())
                Label(
                    "${data.afterLabel} · ${data.name(data.after)} ${data.after.time}",
                    9.5f * data.scale,
                    palette.secondary
                )
            }
        }
        Spacer(GlanceModifier.defaultWeight())
        Spacer(GlanceModifier.height(4.dp))
        Progress(data.progress)
    }
}

@Composable
private fun Timeline(context: Context, data: WidgetData, width: Float, height: Float) {
    val palette = LocalPalette.current
    val grid = data.scale > 1.2f && height >= 125
    val showHeader = height >= 100 && (data.showHeader || (data.showHijri && data.hijri.isNotEmpty())) && (!grid || height >= 250)
    val fontScale = context.resources.configuration.fontScale
    val availableHeight = height - (if (height < 100 || width < 180) 16f else 26f) -
        if (showHeader) 46f else 0f
    val textScale = if (grid) minOf(data.scale,
        ((availableHeight / 2f - 2f) / (25f * fontScale)).coerceAtLeast(.6f))
    else minOf(data.scale,
        ((availableHeight - 6f - 8f * fontScale) / (25f * fontScale)).coerceAtLeast(.6f))
    val nextTimestamp = data.next?.timestamp
    val prayers = data.displayDay.take(6)

    Column(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        if (showHeader) {
            Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                Column(GlanceModifier.defaultWeight()) { Header(data) }
                data.next?.let { Countdown(context, it.timestamp, 10.5f * data.scale, compact = true) }
            }
            Spacer(GlanceModifier.height(7.dp))
        }
        val groups = if (grid) prayers.chunked(3) else listOf(prayers)
        for (group in groups) {
            Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                for (p in group) {
                    val active = p.timestamp == nextTimestamp
                    val passed = p.timestamp <= data.now
                    Column(
                        GlanceModifier.defaultWeight().padding(horizontal = 1.5.dp).then(
                            if (active) GlanceModifier.background(ImageProvider(palette.pill))
                            else GlanceModifier
                        ).padding(vertical = if (grid) 2.dp else 4.dp),
                        horizontalAlignment = Alignment.Horizontal.CenterHorizontally
                    ) {
                        val columnWidth = (width - if (height < 100 || width < 180) 16f else 28f) / group.size - 6f
                        val nameColor = when {
                            active -> palette.accent
                            passed -> palette.muted
                            else -> palette.secondary
                        }
                        val timeColor = when {
                            active -> palette.bright
                            passed -> palette.muted
                            else -> palette.ink
                        }
                        Label(
                            data.name(p),
                            fitSize(context, data.name(p), 9.5f * textScale, columnWidth, active, currentFontScale = true, font = data.font),
                            nameColor,
                            active,
                            align = TextAlign.Center
                        )
                        if (!grid && width >= 260 && data.dual && data.name(p) != data.otherName(p)) {
                            Label(
                                data.otherName(p),
                                fitSize(context, data.otherName(p), 8f * data.scale, columnWidth, font = data.font),
                                palette.muted,
                                align = TextAlign.Center
                            )
                        }
                        Spacer(GlanceModifier.height(1.dp))
                        Label(
                            p.time,
                            fitSize(context, p.time, 11.5f * textScale, columnWidth, true, currentFontScale = true, font = data.font),
                            timeColor,
                            true,
                            align = TextAlign.Center
                        )
                    }
                }
            }
        }
        if (showHeader) {
            Spacer(GlanceModifier.height(7.dp))
            Progress(data.dayProgress)
        }
    }
}

@Composable
private fun ScheduleRows(data: WidgetData, dense: Boolean, denseTextSize: Float? = null, showArabicWhenDense: Boolean = false) {
    val palette = LocalPalette.current
    val nextTimestamp = data.next?.timestamp
    val prayers = data.displayDay.take(6)
    Column(GlanceModifier.fillMaxWidth()) {
        for ((index, p) in prayers.withIndex()) {
            val active = p.timestamp == nextTimestamp
            val passed = p.timestamp <= data.now
            val nameColor = when {
                active -> palette.accent
                passed -> palette.muted
                else -> palette.ink
            }
            val timeColor = when {
                active -> palette.bright
                passed -> palette.muted
                else -> palette.ink
            }
            val rowName = if (data.dual && data.name(p) != data.otherName(p)) {
                "${data.name(p)} · ${data.otherName(p)}"
            } else {
                data.name(p)
            }
            Row(
                GlanceModifier.fillMaxWidth().then(
                    if (active) GlanceModifier.background(ImageProvider(palette.pill))
                    else GlanceModifier
                ).padding(horizontal = if (dense) 6.dp else 8.dp, vertical = if (dense) 2.dp else 4.dp),
                verticalAlignment = Alignment.Vertical.CenterVertically
            ) {
                Label(
                    rowName,
                    if (dense) denseTextSize ?: (10.5f * data.scale) else 12f * data.scale,
                    nameColor,
                    active,
                    modifier = GlanceModifier.defaultWeight()
                )
                if (data.arabic && (!dense || showArabicWhenDense)) {
                    Label(
                        p.ar,
                        (if (dense) 9.5f else 11f) * data.scale,
                        if (active) palette.accent else palette.muted
                    )
                    Spacer(GlanceModifier.width(if (dense) 5.dp else 8.dp))
                }
                Label(p.time, if (dense) denseTextSize ?: (10.5f * data.scale) else 12f * data.scale,
                    timeColor, active || !passed)
            }
            if (!dense && index < prayers.lastIndex) {
                Spacer(GlanceModifier.fillMaxWidth().height(1.dp).background(ColorProvider(palette.divider)))
            }
        }
    }
}

@Composable
private fun Dashboard(context: Context, data: WidgetData, width: Float, height: Float) {
    val palette = LocalPalette.current
    val next = data.next ?: return
    if (height < 225 || (data.scale > 1.2f && height < 400)) {
        val compactData = if (data.scale > 1.2f) {
            data.copy(scale = minOf(data.scale,
                (((height - 28f) / 6f - 2f) / (12f * context.resources.configuration.fontScale))
                    .coerceAtLeast(.6f)))
        } else data
        Row(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
            Column(
                GlanceModifier.defaultWeight().fillMaxHeight()
                    .background(ImageProvider(palette.innerCard))
                    .padding(10.dp),
                verticalAlignment = Alignment.Vertical.CenterVertically
            ) {
                val columnWidth = (width - 64f) / 2f
                if (data.showHeader || (data.showHijri && data.hijri.isNotEmpty())) {
                    Header(compactData, showCrescent = false, compact = true)
                    Spacer(GlanceModifier.height(3.dp))
                }
                Row(verticalAlignment = Alignment.Vertical.CenterVertically) {
                    CrescentMark(11f, palette.accent)
                    Spacer(GlanceModifier.width(4.dp))
                    Label(
                        data.nextLabel.uppercase(),
                        fitSize(context, data.nextLabel.uppercase(), 8.5f * compactData.scale, columnWidth - 18f, true, currentFontScale = true, font = compactData.font),
                        palette.accent,
                        true,
                        modifier = GlanceModifier.defaultWeight()
                    )
                    if (data.arabic) {
                        Label(next.ar, 10.5f * compactData.scale, palette.accent)
                    }
                }
                Spacer(GlanceModifier.height(3.dp))
                Label(
                    data.name(next),
                    fitSize(context, data.name(next), 16f * compactData.scale, columnWidth, true, currentFontScale = true, font = compactData.font),
                    palette.ink,
                    true
                )
                if (data.dual && data.name(next) != data.otherName(next)) {
                    Label(data.otherName(next), 9f * compactData.scale, palette.secondary)
                }
                Label(
                    next.time,
                    fitSize(context, next.time, 23f * compactData.scale, columnWidth, true, currentFontScale = true, font = compactData.font),
                    palette.bright,
                    true
                )
                Spacer(GlanceModifier.height(4.dp))
                Countdown(context, next.timestamp, 10f * compactData.scale, compact = true)
                Spacer(GlanceModifier.defaultWeight())
                Spacer(GlanceModifier.height(4.dp))
                Progress(data.progress)
            }
            Spacer(GlanceModifier.width(8.dp))
            Column(GlanceModifier.defaultWeight(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                ScheduleRows(
                    compactData,
                    dense = true,
                    denseTextSize = dashboardScheduleTextSize(height, data.scale, context.resources.configuration.fontScale),
                    showArabicWhenDense = width >= 270
                )
            }
        }
    } else {
        Column(GlanceModifier.fillMaxSize()) {
            val hasHeader = data.showHeader || (data.showHijri && data.hijri.isNotEmpty())
            if (hasHeader || data.arabic) {
                Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                    Column(GlanceModifier.defaultWeight()) {
                        Header(data, compact = height < 310)
                    }
                    if (data.arabic) Label(next.ar, (if (height < 310) 12f else 14f) * data.scale, palette.accent)
                }
                Spacer(GlanceModifier.height(if (height < 310) 4.dp else 6.dp))
            }
            Column(
                GlanceModifier.fillMaxWidth()
                    .background(ImageProvider(palette.innerCard))
                    .padding(if (height < 310) 9.dp else 11.dp)
            ) {
                Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                    Column(GlanceModifier.defaultWeight()) {
                        Row(verticalAlignment = Alignment.Vertical.CenterVertically) {
                            CrescentMark(11f, palette.accent)
                            Spacer(GlanceModifier.width(4.dp))
                            Label(data.nextLabel.uppercase(), 9f * data.scale, palette.accent, true)
                        }
                        Spacer(GlanceModifier.height(2.dp))
                        Label(data.name(next), 18f * data.scale, palette.ink, true)
                        if (data.dual && data.name(next) != data.otherName(next)) {
                            Label(data.otherName(next), 10f * data.scale, palette.secondary)
                        }
                    }
                    Column(horizontalAlignment = Alignment.Horizontal.End) {
                        Label(next.time, 24f * data.scale, palette.bright, true)
                        Spacer(GlanceModifier.height(2.dp))
                        Countdown(context, next.timestamp, 10f * data.scale, compact = true)
                    }
                }
                Spacer(GlanceModifier.height(if (height < 310) 5.dp else 7.dp))
                Progress(data.progress)
            }
            Spacer(GlanceModifier.height(if (height < 310) 5.dp else 7.dp))
            ScheduleRows(data, dense = height < 310, showArabicWhenDense = width >= 250)
            if (height >= 310) {
                Spacer(GlanceModifier.defaultWeight())
                Label(data.method, 9f * data.scale, palette.muted)
            }
        }
    }
}

@Composable
private fun Arc(context: Context, data: WidgetData, width: Float, height: Float) {
    val palette = LocalPalette.current
    val next = data.next ?: return
    val wide = width >= 270
    Row(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        val arcSize = minOf(if (wide) width * .45f else width - 16f, height - 16f, 165f).coerceAtLeast(72f)
        Box(GlanceModifier.size(arcSize.dp), contentAlignment = Alignment.Center) {
            Image(ImageProvider(arcBitmap(data.progress, palette)), null, GlanceModifier.fillMaxSize())
            Column(
                horizontalAlignment = Alignment.Horizontal.CenterHorizontally,
                verticalAlignment = Alignment.Vertical.CenterVertically
            ) {
                Label(
                    data.name(next),
                    fitSize(context, data.name(next), 11.5f * data.scale, arcSize * 0.62f, true, font = data.font),
                    palette.secondary,
                    true,
                    align = TextAlign.Center
                )
                if (!wide && data.dual && data.name(next) != data.otherName(next)) {
                    Label(data.otherName(next), 8.5f * data.scale, palette.muted, align = TextAlign.Center)
                }
                Label(
                    next.time,
                    fitSize(context, next.time, 22f * data.scale, arcSize * 0.66f, true, font = data.font),
                    palette.bright,
                    true,
                    align = TextAlign.Center
                )
                Spacer(GlanceModifier.height(2.dp))
                Countdown(context, next.timestamp, 10.5f * data.scale, compact = true, framed = false)
            }
        }
        if (wide) {
            Spacer(GlanceModifier.width(10.dp))
            Column(GlanceModifier.defaultWeight(), verticalAlignment = Alignment.Vertical.CenterVertically) {
                Header(data)
                if (data.arabic) {
                    Spacer(GlanceModifier.height(2.dp))
                    Label(next.ar, 15.5f * data.scale, palette.accent)
                }
                Spacer(GlanceModifier.height(6.dp))
                data.previous?.let {
                    Label("${data.name(it)}  ${it.time}", 10f * data.scale, palette.muted)
                    Spacer(GlanceModifier.height(2.dp))
                }
                Row(
                    GlanceModifier.background(ImageProvider(palette.pill))
                        .padding(horizontal = 8.dp, vertical = 3.dp),
                    verticalAlignment = Alignment.Vertical.CenterVertically
                ) {
                    val activeLabel = if (data.dual && data.name(next) != data.otherName(next)) {
                        "${data.name(next)} · ${data.otherName(next)}  ${next.time}"
                    } else {
                        "${data.name(next)}  ${next.time}"
                    }
                    Label(activeLabel, 11f * data.scale, palette.bright, true)
                }
                data.after?.let {
                    Spacer(GlanceModifier.height(2.dp))
                    Label("${data.name(it)}  ${it.time}", 10f * data.scale, palette.secondary)
                }
            }
        }
    }
}

@Composable
private fun Pill(context: Context, data: WidgetData, width: Float, height: Float) {
    val palette = LocalPalette.current
    val next = data.next ?: return
    Column(GlanceModifier.fillMaxSize(), verticalAlignment = Alignment.Vertical.CenterVertically) {
        Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.Vertical.CenterVertically) {
            CrescentMark(18f, palette.accent)
            Spacer(GlanceModifier.width(8.dp))
            Column(GlanceModifier.defaultWeight()) {
                if (width < 235) {
                    Label(data.name(next), 10.5f * data.scale, palette.secondary, true)
                    if (data.dual && data.name(next) != data.otherName(next)) {
                        Label(data.otherName(next), 8.5f * data.scale, palette.muted)
                    }
                    Label(next.time, 15.5f * data.scale, palette.bright, true)
                } else {
                    Row(verticalAlignment = Alignment.Vertical.CenterVertically) {
                        Label(
                            if (data.dual && data.name(next) != data.otherName(next)) {
                                "${data.name(next)} · ${data.otherName(next)}"
                            } else {
                                data.name(next)
                            },
                            14f * data.scale,
                            palette.ink,
                            true
                        )
                        Spacer(GlanceModifier.width(6.dp))
                        Label(next.time, 14.5f * data.scale, palette.bright, true)
                    }
                }
            }
            if (width >= 195 && data.arabic) {
                Label(next.ar, 13f * data.scale, palette.accent)
                Spacer(GlanceModifier.width(6.dp))
            }
            Countdown(context, next.timestamp, 10f * data.scale, compact = true)
            if (width >= 315 && data.after != null) {
                Spacer(GlanceModifier.width(8.dp))
                Column(horizontalAlignment = Alignment.Horizontal.End) {
                    Label(data.afterLabel, 8.5f * data.scale, palette.muted)
                    Label("${data.name(data.after)} ${data.after.time}", 9.5f * data.scale, palette.secondary)
                }
            }
        }
        if (width >= 235 && height >= 72) {
            if (data.showHeader) {
                Spacer(GlanceModifier.height(3.dp))
                Label(
                    if (data.showHijri && data.hijri.isNotEmpty()) "${data.location} · ${data.hijri}" else data.location,
                    9f * data.scale,
                    palette.muted
                )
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
            val raw = state.preferences.getString("minar_widget_data", null)
            val parsed = remember(raw) { parseWidgetPayload(raw) }
            val data = resolveWidgetData(parsed, System.currentTimeMillis())
            val size = LocalSize.current
            val width = size.width.value
            val height = size.height.value
            val theme = data?.theme ?: "navy"
            val palette = resolvePalette(theme, data?.accent ?: "gold")
            val widgetFont = data?.font ?: "sans"
            CompositionLocalProvider(
                LocalPalette provides palette,
                LocalWidgetFont provides widgetFont
            ) {
                Box(
                    GlanceModifier.fillMaxSize()
                        .background(ImageProvider(background(theme)))
                        .clickable(actionStartActivity(Intent(context, MainActivity::class.java)))
                        .padding(if (height < 95 || width < 175) 10.dp else 14.dp)
                ) {
                    if (data == null || data.next == null || data.displayDay.isEmpty()) {
                        Row(verticalAlignment = Alignment.Vertical.CenterVertically) {
                            CrescentMark(14f, palette.accent)
                            Spacer(GlanceModifier.width(6.dp))
                            Label(data?.refreshLabel ?: "Open Minar to update prayer times", 11.5f, palette.secondary, maxLines = 2)
                        }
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

abstract class MinarWidgetReceiver<T : GlanceAppWidget> : HomeWidgetGlanceWidgetReceiver<T>() {
    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        WidgetUpdateScheduler.pruneAndArmNext(context, catchUp = false)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        if (!WidgetUpdateScheduler.hasPlacedWidgets(context)) {
            WidgetUpdateScheduler.cancel(context)
        }
    }
}

class HeroWidgetReceiver : MinarWidgetReceiver<HeroWidget>() { override val glanceAppWidget = HeroWidget() }
class TimelineWidgetReceiver : MinarWidgetReceiver<TimelineWidget>() { override val glanceAppWidget = TimelineWidget() }
class DashboardWidgetReceiver : MinarWidgetReceiver<DashboardWidget>() { override val glanceAppWidget = DashboardWidget() }
class ArcWidgetReceiver : MinarWidgetReceiver<ArcWidget>() { override val glanceAppWidget = ArcWidget() }
class PillWidgetReceiver : MinarWidgetReceiver<PillWidget>() { override val glanceAppWidget = PillWidget() }
