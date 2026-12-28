package com.minar.app

import android.content.Context
import android.util.Log
import androidx.glance.appwidget.updateAll
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.dexterous.flutterlocalnotifications.MinarScheduledNotificationAccess
import com.dexterous.flutterlocalnotifications.models.NotificationDetails
import com.minar.app.notifications.PinnedNotificationHandler
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.Instant
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.TimeUnit

object ScheduleRefreshScheduler {
    private const val WORK_NAME = "minar_periodic_schedule_refresh"
    private const val PREFS_NAME = "minar_bg_refresh_prefs"
    private const val KEY_LAST_REFRESH_MS = "last_background_refresh_ms"
    private const val KEY_SCHEDULED = "is_scheduled"
    private const val KEY_INTERVAL_VERSION = "refresh_interval_version"
    private const val CURRENT_INTERVAL_VERSION = 2

    fun ensureScheduled(context: Context) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val savedVersion = prefs.getInt(KEY_INTERVAL_VERSION, 0)
            val policy = if (savedVersion < CURRENT_INTERVAL_VERSION) {
                ExistingPeriodicWorkPolicy.UPDATE
            } else {
                ExistingPeriodicWorkPolicy.KEEP
            }

            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .setRequiresBatteryNotLow(true)
                .build()

            val request = PeriodicWorkRequestBuilder<ScheduleRefreshWorker>(
                3, TimeUnit.DAYS,
                6, TimeUnit.HOURS
            )
                .setConstraints(constraints)
                .build()

            WorkManager.getInstance(context.applicationContext).enqueueUniquePeriodicWork(
                WORK_NAME,
                policy,
                request
            )
            prefs.edit()
                .putBoolean(KEY_SCHEDULED, true)
                .putInt(KEY_INTERVAL_VERSION, CURRENT_INTERVAL_VERSION)
                .apply()
        } catch (error: Exception) {
            Log.e("MinarRefresh", "Failed to schedule periodic refresh", error)
        }
    }

    fun isScheduled(context: Context): Boolean {
        return try {
            val infos = WorkManager.getInstance(context.applicationContext)
                .getWorkInfosForUniqueWork(WORK_NAME)
                .get(500, TimeUnit.MILLISECONDS)
            infos.any { info ->
                info.state == WorkInfo.State.ENQUEUED ||
                    info.state == WorkInfo.State.RUNNING ||
                    info.state == WorkInfo.State.BLOCKED
            }
        } catch (error: Exception) {
            Log.w("MinarRefresh", "Failed to query WorkManager schedule state", error)
            false
        }
    }

    fun lastRefreshMs(context: Context): Long {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getLong(KEY_LAST_REFRESH_MS, 0L)
    }

    fun recordRefresh(context: Context, timestampMs: Long) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putLong(KEY_LAST_REFRESH_MS, timestampMs)
            .putBoolean(KEY_SCHEDULED, true)
            .apply()
    }
}

/**
 * Lightweight, zero-Flutter-engine background worker that silently renews the
 * cached prayer schedule before it expires, then refreshes Android Glance
 * widgets and the pinned notification without waking the Flutter runtime.
 */
class ScheduleRefreshWorker(
    appContext: Context,
    params: WorkerParameters
) : CoroutineWorker(appContext, params) {

    companion object {
        private const val TAG = "MinarRefreshWorker"
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"
        private const val HOME_WIDGET_PREFS = "HomeWidgetPreferences"
        private const val DOUBLE_PREFIX = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu"
        private const val MIN_REMAINING_DAYS = 7
        private const val KEY_DIYANET_HEAL_DONE = "diyanet_lookup_healed_v1"
        private val VALID_PRE_PRAYER_OFFSETS = setOf(0, 5, 10, 15, 20, 30)
        private val PAREN_REGION_REGEX = Regex("\\(([^)]+)\\)")
        private val STOP_WORDS = setOf(
            "kommune", "municipality", "county", "district", "city",
            "town", "province", "region", "shahr", "sehir", "ili", "ilcesi"
        )
        private val CITY_QUERY_ALIASES = mapOf(
            "copenhagen" to listOf("kopenhag"),
            "kobenhavn" to listOf("kopenhag"),
            "kopenhagen" to listOf("kopenhag"),
            "munich" to listOf("munih"),
            "munchen" to listOf("munih"),
            "cologne" to listOf("koln"),
            "vienna" to listOf("viyana"),
            "brussels" to listOf("bruksel"),
            "geneva" to listOf("cenevre"),
            "zurich" to listOf("zurih"),
            "rome" to listOf("roma"),
            "milan" to listOf("milano"),
            "naples" to listOf("napoli"),
            "venice" to listOf("venedik"),
            "athens" to listOf("atina"),
            "prague" to listOf("prag"),
            "warsaw" to listOf("varsova"),
            "lisbon" to listOf("lizbon"),
            "moscow" to listOf("moskova"),
            "the hague" to listOf("lahey"),
            "den haag" to listOf("lahey"),
            "gothenburg" to listOf("goteborg"),
            "cairo" to listOf("kahire"),
            "algiers" to listOf("cezayir"),
            "tunis" to listOf("tunus"),
            "mecca" to listOf("mekke"),
            "makkah" to listOf("mekke"),
            "medina" to listOf("medine"),
            "jerusalem" to listOf("kudus"),
            "damascus" to listOf("sam"),
            "beirut" to listOf("beyrut"),
            "baghdad" to listOf("bagdat"),
            "bucharest" to listOf("bukres"),
            "sofia" to listOf("sofya"),
            "belgrade" to listOf("belgrad"),
            "sarajevo" to listOf("saraybosna"),
            "skopje" to listOf("uskup"),
            "nicosia" to listOf("lefkosa")
        )
        private val COUNTRY_ALIASES = mapOf(
            "turkiye" to "turkey",
            "danmark" to "denmark",
            "danimarka" to "denmark",
            "deutschland" to "germany",
            "almanya" to "germany",
            "usa" to "united states",
            "us" to "united states",
            "abd" to "united states",
            "amerika" to "united states",
            "united states of america" to "united states",
            "uk" to "united kingdom",
            "gb" to "united kingdom",
            "great britain" to "united kingdom",
            "england" to "united kingdom",
            "scotland" to "united kingdom",
            "wales" to "united kingdom",
            "ingiltere" to "united kingdom",
            "birlesik krallik" to "united kingdom",
            "kanada" to "canada",
            "fransa" to "france",
            "sverige" to "sweden",
            "isvec" to "sweden",
            "norge" to "norway",
            "norvec" to "norway",
            "finlandiya" to "finland",
            "nederland" to "netherlands",
            "hollanda" to "netherlands",
            "belcika" to "belgium",
            "avusturya" to "austria",
            "isvicre" to "switzerland",
            "italya" to "italy",
            "ispanya" to "spain",
            "portekiz" to "portugal",
            "yunanistan" to "greece",
            "bulgaristan" to "bulgaria",
            "romanya" to "romania",
            "macaristan" to "hungary",
            "polonya" to "poland",
            "cek cumhuriyeti" to "czechia",
            "czech republic" to "czechia",
            "slovakya" to "slovakia",
            "slovenya" to "slovenia",
            "hirvatistan" to "croatia",
            "bosna hersek" to "bosnia and herzegovina",
            "sirbistan" to "serbia",
            "karadag" to "montenegro",
            "arnavutluk" to "albania",
            "makedonya" to "north macedonia",
            "kosova" to "kosovo",
            "irlanda" to "ireland",
            "izlanda" to "iceland",
            "luksemburg" to "luxembourg",
            "ukrayna" to "ukraine",
            "rusya" to "russia",
            "azerbaycan" to "azerbaijan",
            "kuzey kibris" to "cyprus",
            "kibris" to "cyprus",
            "avustralya" to "australia",
            "yeni zelanda" to "new zealand",
            "japonya" to "japan",
            "guney kore" to "south korea",
            "cin" to "china",
            "hindistan" to "india",
            "endonezya" to "indonesia",
            "malezya" to "malaysia",
            "singapur" to "singapore",
            "banglades" to "bangladesh",
            "s. arabistan" to "saudi arabia",
            "suudi arabistan" to "saudi arabia",
            "birlesik arap emirligi" to "united arab emirates",
            "uae" to "united arab emirates",
            "katar" to "qatar",
            "kuveyt" to "kuwait",
            "bahreyn" to "bahrain",
            "umman" to "oman",
            "urdun" to "jordan",
            "lubnan" to "lebanon",
            "irak" to "iraq",
            "suriye" to "syria",
            "filistin" to "palestine",
            "kudus" to "palestine",
            "misir" to "egypt",
            "fas" to "morocco",
            "cezayir" to "algeria",
            "tunus" to "tunisia",
            "guney afrika" to "south africa",
            "brezilya" to "brazil",
            "arjantin" to "argentina",
            "meksika" to "mexico"
        )

        internal fun normalizePlace(input: String): String {
            val sb = StringBuilder()
            for (ch in input.trim().replace(Regex("\\s+"), " ")) {
                val mapped = when (ch) {
                    'ı', 'İ' -> "i"
                    'ş', 'Ş' -> "s"
                    'ğ', 'Ğ' -> "g"
                    'ü', 'Ü' -> "u"
                    'ö', 'Ö' -> "o"
                    'ç', 'Ç' -> "c"
                    'ä', 'Ä', 'å', 'Å' -> "a"
                    'ø', 'Ø' -> "o"
                    'æ', 'Æ' -> "ae"
                    'é', 'è', 'ê', 'ë' -> "e"
                    'á', 'à', 'â' -> "a"
                    'í', 'î' -> "i"
                    'ó', 'ô' -> "o"
                    'ú', 'û' -> "u"
                    'ß' -> "ss"
                    else -> ch.lowercaseChar().toString()
                }
                sb.append(mapped)
            }
            return sb.toString()
        }

        internal fun countriesMatch(candidate: String, query: String): Boolean {
            val c = normalizePlace(candidate)
            val q = normalizePlace(query)
            if (q.isEmpty()) return true
            if (c == q) return true
            return (COUNTRY_ALIASES[c] ?: c) == (COUNTRY_ALIASES[q] ?: q)
        }

        internal fun pickMatchingDistrictId(
            candidates: List<DistrictCandidate>,
            targetNames: Set<String>,
            expectedCountry: String,
            expectedRegion: String?,
            countryNameById: Map<String, String>,
            stateNamesByCountry: (String) -> Map<String, String> = { emptyMap() },
        ): String? {
            val strictCountry = expectedCountry.trim().isNotEmpty()
            val exactMatches = mutableListOf<DistrictCandidate>()
            for (item in candidates) {
                val names = listOf(item.name, item.nameEn).filter { it.isNotBlank() }
                val matchedName = names.any { raw ->
                    val stripped = raw.substringBefore('(').trim()
                    normalizePlace(stripped) in targetNames || normalizePlace(raw) in targetNames
                }
                if (!matchedName) continue

                if (strictCountry) {
                    val resolvedCountry = item.countryName?.takeIf { it.isNotBlank() }
                        ?: item.countryId?.takeIf { it.isNotBlank() }?.let { countryNameById[it] }
                    if (resolvedCountry == null || !countriesMatch(resolvedCountry, expectedCountry)) {
                        continue
                    }
                }
                exactMatches.add(item)
            }

            if (exactMatches.size == 1) {
                return exactMatches[0].id.ifEmpty { null }
            }
            if (exactMatches.size > 1 && !expectedRegion.isNullOrBlank()) {
                val normRegion = normalizePlace(expectedRegion)
                val regionMatches = exactMatches.filter { item ->
                    val resolvedRegion = item.stateName?.takeIf { it.isNotBlank() }
                        ?: PAREN_REGION_REGEX.find(item.nameEn.ifEmpty { item.name })
                            ?.groupValues?.getOrNull(1)?.trim()
                        ?: if (!item.countryId.isNullOrBlank() && !item.stateId.isNullOrBlank()) {
                            stateNamesByCountry(item.countryId)[item.stateId]
                        } else {
                            null
                        }
                    if (resolvedRegion.isNullOrBlank()) return@filter false
                    val candidate = normalizePlace(resolvedRegion)
                    candidate == normRegion || candidate.contains(normRegion) || normRegion.contains(candidate)
                }
                if (regionMatches.size == 1) {
                    return regionMatches[0].id.ifEmpty { null }
                }
            }
            return null
        }

        internal fun formatPrayerEnteredBody(language: String, prayerName: String): String =
            when (language) {
                "tr" -> "$prayerName vakti girdi."
                "da" -> "Tid til $prayerName bøn."
                "de" -> "Zeit für das $prayerName-Gebet."
                "ar" -> "حان وقت صلاة $prayerName."
                else -> "Time for $prayerName prayer."
            }

        internal fun formatPrePrayerTitle(
            language: String,
            prayerName: String,
            minutes: Int,
        ): String = when (language) {
            "tr" -> "$prayerName vaktine $minutes dk kaldı"
            "da" -> "$prayerName om $minutes min"
            "de" -> "$prayerName in $minutes Min."
            "ar" -> "$prayerName بعد $minutes دقيقة"
            else -> "$prayerName in $minutes min"
        }

        internal fun formatPrePrayerBody(
            language: String,
            prayerName: String,
            time: String,
        ): String = when (language) {
            "tr" -> "$prayerName vakti $time saatinde girecek."
            "da" -> "$prayerName begynder kl. $time."
            "de" -> "$prayerName beginnt um $time."
            "ar" -> "يحين وقت $prayerName الساعة $time."
            else -> "$prayerName begins at $time."
        }

        internal fun buildWidgetTransitionTimes(
            days: List<ParsedDay>,
            nowMs: Long,
        ): List<Long> {
            val times = mutableListOf<Long>()
            for (day in days.take(4)) {
                if (day.dateStartMs > nowMs) times.add(day.dateStartMs)
                for (prayer in day.prayers) {
                    if (prayer.timestamp > nowMs) times.add(prayer.timestamp)
                }
            }
            return times.distinct().sorted()
        }

        internal fun buildNativePrayerAlerts(
            days: List<ParsedDay>,
            nowMs: Long,
            zoneId: ZoneId,
            canExact: Boolean,
            language: String,
            useTurkish: Boolean,
            enabledPrayers: Map<String, Boolean>,
            prePrayerMinutes: Int,
            mutedEpochMs: Long?,
            maxDays: Int = 8,
        ): List<NotificationDetails> {
            val alerts = mutableListOf<NotificationDetails>()
            val limit = minOf(days.size, maxDays)
            val formatter = DateTimeFormatter.ISO_LOCAL_DATE_TIME
            for (dayIdx in 0 until limit) {
                val day = days[dayIdx]
                for (pIdx in day.prayers.indices) {
                    val prayer = day.prayers[pIdx]
                    val isEnabled = enabledPrayers[prayer.id] ?: (prayer.id != "sunrise")
                    if (!isEnabled) continue
                    if (mutedEpochMs != null && prayer.timestamp == mutedEpochMs) continue

                    val prayerName = when {
                        language == "ar" -> prayer.arabicName
                        useTurkish -> prayer.turkishName
                        else -> prayer.englishName
                    }

                    if (prePrayerMinutes > 0) {
                        val preMs = prayer.timestamp - prePrayerMinutes * 60_000L
                        val preZoned = Instant.ofEpochMilli(preMs).atZone(zoneId)
                        val preLocal = LocalDateTime.of(
                            preZoned.year,
                            preZoned.monthValue,
                            preZoned.dayOfMonth,
                            preZoned.hour,
                            preZoned.minute,
                        )
                        val preAlignedMs = preLocal.atZone(zoneId).toInstant().toEpochMilli()
                        if (preAlignedMs > nowMs) {
                            alerts.add(
                                MinarScheduledNotificationAccess.buildPrayerAlertDetails(
                                    200 + dayIdx * 10 + pIdx,
                                    formatPrePrayerTitle(language, prayerName, prePrayerMinutes),
                                    formatPrePrayerBody(language, prayerName, prayer.time),
                                    preLocal.format(formatter),
                                    zoneId.id,
                                    canExact,
                                    "minar-prayer-v1:$preAlignedMs:$canExact",
                                )
                            )
                        }
                    }

                    val zoned = Instant.ofEpochMilli(prayer.timestamp).atZone(zoneId)
                    val local = LocalDateTime.of(
                        zoned.year,
                        zoned.monthValue,
                        zoned.dayOfMonth,
                        zoned.hour,
                        zoned.minute,
                    )
                    val alignedMs = local.atZone(zoneId).toInstant().toEpochMilli()
                    if (alignedMs > nowMs) {
                        alerts.add(
                            MinarScheduledNotificationAccess.buildPrayerAlertDetails(
                                dayIdx * 10 + pIdx,
                                "$prayerName (${prayer.time})",
                                formatPrayerEnteredBody(language, prayerName),
                                local.format(formatter),
                                zoneId.id,
                                canExact,
                                "minar-prayer-v1:$alignedMs:$canExact",
                            )
                        )
                    }
                }
            }
            return alerts
        }
    }

    internal data class DistrictCandidate(
        val id: String,
        val name: String,
        val nameEn: String,
        val countryId: String? = null,
        val stateId: String? = null,
        val countryName: String? = null,
        val stateName: String? = null,
    )

    internal data class ParsedPrayer(
        val id: String,
        val englishName: String,
        val turkishName: String,
        val arabicName: String,
        val time: String,
        val timestamp: Long
    )

    internal data class ParsedDay(
        val dateStartMs: Long,
        val gregorianDate: String,
        val hijriDate: String,
        val prayers: List<ParsedPrayer>
    )

    override suspend fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val city = prefs.getString("flutter.minar_city", null)?.trim()
        val country = prefs.getString("flutter.minar_country", null)?.trim() ?: ""
        if (city.isNullOrEmpty()) return Result.success()

        val nowMs = System.currentTimeMillis()
        val startOfToday = startOfDayMs(nowMs)
        val methodId = readFlutterInt(prefs, "flutter.minar_method", 13)
        val districtId = prefs.getString("flutter.minar_district_id", null)?.trim()
        val region = prefs.getString("flutter.minar_region", null)?.trim()
        val rawWeekly = prefs.getString("flutter.minar_cached_weekly_schedule", null)
        val remainingDays = countRemainingCachedDays(rawWeekly, startOfToday)
        val needsDiyanetHeal = methodId == 13 &&
            districtId.isNullOrEmpty() &&
            !prefs.getBoolean(KEY_DIYANET_HEAL_DONE, false)

        // Battery-first: skip network entirely while > 7 days are still cached,
        // but still roll forward native prayer alerts and widget transition alarms.
        if (remainingDays > MIN_REMAINING_DAYS && !needsDiyanetHeal) {
            val cachedDays = parseCachedWeeklyDays(rawWeekly, startOfToday)
            if (cachedDays.isNotEmpty()) {
                val offsets = readPrayerOffsets(prefs)
                val adjustedDays = applyOffsets(cachedDays, offsets)
                rescheduleNativeAlarms(prefs, adjustedDays, nowMs, methodId)
            }
            return Result.success()
        }

        val asrSchool = readFlutterInt(prefs, "flutter.minar_asr_school", 0)
        val highLatRule = readFlutterInt(prefs, "flutter.minar_high_latitude_rule", 0)
        val lat = readFlutterDouble(prefs, "flutter.minar_latitude")
        val lon = readFlutterDouble(prefs, "flutter.minar_longitude")
        var resolvedDistrictId: String? = districtId

        val fetchedDays: List<ParsedDay>? = withContext(Dispatchers.IO) {
            try {
                if (methodId == 13) {
                    val diyanet = fetchDiyanetDays(city, country, region, districtId)
                    if (diyanet != null) {
                        resolvedDistrictId = diyanet.first
                        diyanet.second
                    } else {
                        fetchAlAdhanDays(city, country, lat, lon, methodId, asrSchool, highLatRule)
                    }
                } else {
                    fetchAlAdhanDays(city, country, lat, lon, methodId, asrSchool, highLatRule)
                }
            } catch (error: Exception) {
                Log.w(TAG, "Background schedule fetch failed, attempt $runAttemptCount", error)
                null
            }
        }

        if (fetchedDays.isNullOrEmpty()) {
            return if (shouldRetryBackgroundRefresh(runAttemptCount)) Result.retry() else Result.failure()
        }

        try {
            persistToFlutterCache(prefs, city, country, methodId, fetchedDays)
            val edit = prefs.edit()
            if (!resolvedDistrictId.isNullOrEmpty() && resolvedDistrictId != districtId) {
                edit.putString("flutter.minar_district_id", resolvedDistrictId)
            }
            if (needsDiyanetHeal) {
                edit.putBoolean(KEY_DIYANET_HEAL_DONE, true)
            }
            edit.apply()
            val offsets = readPrayerOffsets(prefs)
            val adjustedDays = applyOffsets(fetchedDays, offsets)
            updateHomeWidgetPayload(adjustedDays)
            updatePinnedNotificationPayload(adjustedDays)
            rescheduleNativeAlarms(prefs, adjustedDays, nowMs, methodId)
            ScheduleRefreshScheduler.recordRefresh(applicationContext, nowMs)
        } catch (error: Exception) {
            Log.e(TAG, "Failed persisting background refresh", error)
            return if (shouldRetryBackgroundRefresh(runAttemptCount)) Result.retry() else Result.failure()
        }

        return Result.success()
    }

    private fun readFlutterInt(
        prefs: android.content.SharedPreferences,
        key: String,
        defaultValue: Int
    ): Int = try {
        prefs.getLong(key, defaultValue.toLong()).toInt()
    } catch (_: ClassCastException) {
        prefs.getInt(key, defaultValue)
    }

    private fun readPrayerOffsets(
        prefs: android.content.SharedPreferences
    ): Map<String, Int> = mapOf(
        "fajr" to readFlutterInt(prefs, "flutter.minar_offset_fajr", 0).coerceIn(-15, 15),
        "sunrise" to readFlutterInt(prefs, "flutter.minar_offset_sunrise", 0).coerceIn(-15, 15),
        "dhuhr" to readFlutterInt(prefs, "flutter.minar_offset_dhuhr", 0).coerceIn(-15, 15),
        "asr" to readFlutterInt(prefs, "flutter.minar_offset_asr", 0).coerceIn(-15, 15),
        "maghrib" to readFlutterInt(prefs, "flutter.minar_offset_maghrib", 0).coerceIn(-15, 15),
        "isha" to readFlutterInt(prefs, "flutter.minar_offset_isha", 0).coerceIn(-15, 15)
    )

    private fun applyOffsets(days: List<ParsedDay>, offsets: Map<String, Int>): List<ParsedDay> {
        if (offsets.values.all { it == 0 }) return days
        return days.map { day ->
            day.copy(prayers = day.prayers.map { p ->
                val shift = offsets[p.id] ?: 0
                if (shift == 0) p else {
                    val cal = Calendar.getInstance().apply {
                        timeInMillis = p.timestamp + shift * 60_000L
                    }
                    p.copy(
                        time = String.format(
                            Locale.US,
                            "%02d:%02d",
                            cal.get(Calendar.HOUR_OF_DAY),
                            cal.get(Calendar.MINUTE)
                        ),
                        timestamp = cal.timeInMillis
                    )
                }
            })
        }
    }

    private fun readFlutterDouble(
        prefs: android.content.SharedPreferences,
        key: String
    ): Double? {
        val raw = prefs.getString(key, null) ?: return null
        val cleaned = if (raw.startsWith(DOUBLE_PREFIX)) {
            raw.removePrefix(DOUBLE_PREFIX)
        } else {
            raw
        }
        return cleaned.toDoubleOrNull()
    }

    private fun startOfDayMs(timeMs: Long): Long {
        return Calendar.getInstance().apply {
            timeInMillis = timeMs
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
    }

    private fun countRemainingCachedDays(rawWeekly: String?, startOfToday: Long): Int {
        if (rawWeekly.isNullOrEmpty()) return 0
        return try {
            val json = JSONObject(rawWeekly)
            val days = json.optJSONArray("days") ?: return 0
            var count = 0
            for (i in 0 until days.length()) {
                val day = days.optJSONObject(i) ?: continue
                val dateMs = day.optLong("date", 0L)
                if (dateMs >= startOfToday) count++
            }
            count
        } catch (_: Exception) {
            0
        }
    }

    private fun httpGetJson(urlString: String): JSONObject? {
        val conn = (URL(urlString).openConnection() as HttpURLConnection).apply {
            connectTimeout = 8000
            readTimeout = 8000
            requestMethod = "GET"
            setRequestProperty("Accept", "application/json")
        }
        return try {
            if (conn.responseCode != HttpURLConnection.HTTP_OK) return null
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            JSONObject(body)
        } finally {
            conn.disconnect()
        }
    }

    private fun fetchDiyanetDays(
        city: String,
        country: String,
        region: String?,
        savedDistrictId: String?
    ): Pair<String, List<ParsedDay>>? {
        val districtId = if (!savedDistrictId.isNullOrEmpty()) {
            savedDistrictId
        } else {
            searchDiyanetDistrictId(city, country, region) ?: return null
        }

        val cal = Calendar.getInstance()
        val todayStr = String.format(
            Locale.US,
            "%04d-%02d-%02d",
            cal.get(Calendar.YEAR),
            cal.get(Calendar.MONTH) + 1,
            cal.get(Calendar.DAY_OF_MONTH)
        )

        val byDate = linkedMapOf<String, JSONObject>()
        val monthly = httpGetJson("https://ezanvakti.imsakiyem.com/api/prayer-times/$districtId/monthly")
        monthly?.optJSONArray("data")?.let { data ->
            for (i in 0 until data.length()) {
                val day = data.optJSONObject(i) ?: continue
                val rawDate = day.optString("date").substringBefore('T')
                if (rawDate.isNotEmpty() && !byDate.containsKey(rawDate)) {
                    byDate[rawDate] = day
                }
            }
        }

        val upcomingMonthlyCount = byDate.keys.count { it >= todayStr }
        if (monthly == null || upcomingMonthlyCount < MIN_REMAINING_DAYS) {
            val weekly = httpGetJson("https://ezanvakti.imsakiyem.com/api/prayer-times/$districtId/weekly")
            weekly?.optJSONArray("data")?.let { data ->
                for (i in 0 until data.length()) {
                    val day = data.optJSONObject(i) ?: continue
                    val rawDate = day.optString("date").substringBefore('T')
                    if (rawDate.isNotEmpty() && !byDate.containsKey(rawDate)) {
                        byDate[rawDate] = day
                    }
                }
            }
        }
        if (byDate.isEmpty()) return null

        val sorted = byDate.keys.sorted()
        val targetKeys = sorted.filter { it >= todayStr }.take(31).ifEmpty { sorted.take(31) }

        val result = mutableListOf<ParsedDay>()
        for (dateKey in targetKeys) {
            val dayObj = byDate[dateKey] ?: continue
            parseDiyanetDay(dateKey, dayObj)?.let { result.add(it) }
        }
        return if (result.isEmpty()) null else districtId to result
    }

    private fun fetchDiyanetLookupMap(url: String): Map<String, String> {
        val json = httpGetJson(url) ?: return emptyMap()
        val data = json.optJSONArray("data") ?: return emptyMap()
        val map = mutableMapOf<String, String>()
        for (i in 0 until data.length()) {
            val item = data.optJSONObject(i) ?: continue
            val id = item.optString("_id").ifEmpty { continue }
            val name = item.optString("name_en").ifEmpty { item.optString("name") }.trim()
            if (name.isNotEmpty()) map[id] = name
        }
        return map
    }

    private fun searchDiyanetDistrictId(
        city: String,
        country: String,
        region: String?
    ): String? {
        val normCity = normalizePlace(city)
        if (normCity.isEmpty()) return null
        val tokens = normCity.split(Regex("[\\s\\-_,]+"))
            .filter { it.isNotEmpty() && it !in STOP_WORDS }
        val searchWords = tokens.ifEmpty { listOf(normCity) }
        val aliases = CITY_QUERY_ALIASES[normCity]
            ?: CITY_QUERY_ALIASES[searchWords.first()]
            ?: emptyList()
        val queries = buildList {
            add(searchWords.first())
            if (searchWords.size > 1) add(normCity)
            addAll(aliases)
        }.distinct()

        var countriesCache: Map<String, String>? = null
        val statesCache = mutableMapOf<String, Map<String, String>>()

        for (q in queries) {
            val encoded = URLEncoder.encode(q.lowercase(Locale.US), "UTF-8")
            val json = httpGetJson("https://ezanvakti.imsakiyem.com/api/locations/search/districts?q=$encoded")
                ?: continue
            val data = json.optJSONArray("data") ?: continue
            if (data.length() == 0) continue

            if (country.isNotBlank() && countriesCache == null) {
                countriesCache = fetchDiyanetLookupMap("https://ezanvakti.imsakiyem.com/api/locations/countries")
            }

            val candidates = buildList {
                for (i in 0 until data.length()) {
                    val item = data.optJSONObject(i) ?: continue
                    val id = item.optString("_id").ifEmpty { continue }
                    add(
                        DistrictCandidate(
                            id = id,
                            name = item.optString("name"),
                            nameEn = item.optString("name_en"),
                            countryId = item.optString("country_id").takeIf { it.isNotBlank() },
                            stateId = item.optString("state_id").takeIf { it.isNotBlank() },
                            countryName = listOf("country_name_en", "country_name", "country_en", "country")
                                .firstNotNullOfOrNull { k -> item.optString(k).takeIf { it.isNotBlank() } },
                            stateName = listOf("state_name_en", "state_name", "state_en", "state", "region")
                                .firstNotNullOfOrNull { k -> item.optString(k).takeIf { it.isNotBlank() } },
                        )
                    )
                }
            }

            val targetNames = (listOf(normCity, q) + aliases).toSet()
            val matched = pickMatchingDistrictId(
                candidates = candidates,
                targetNames = targetNames,
                expectedCountry = country,
                expectedRegion = region,
                countryNameById = countriesCache.orEmpty(),
                stateNamesByCountry = { countryId ->
                    statesCache.getOrPut(countryId) {
                        fetchDiyanetLookupMap(
                            "https://ezanvakti.imsakiyem.com/api/locations/states?countryId=$countryId"
                        )
                    }
                }
            )
            if (matched != null) return matched
        }
        return null
    }

    private fun parseDiyanetDay(dateKey: String, dayObj: JSONObject): ParsedDay? {
        val parts = dateKey.split("-")
        if (parts.size < 3) return null
        val year = parts[0].toIntOrNull() ?: return null
        val month = parts[1].toIntOrNull() ?: return null
        val day = parts[2].toIntOrNull() ?: return null
        val times = dayObj.optJSONObject("times") ?: return null

        val fajr = times.optString("imsak")
        val sunrise = times.optString("gunes")
        val dhuhr = times.optString("ogle")
        val asr = times.optString("ikindi")
        val maghrib = times.optString("aksam")
        val isha = times.optString("yatsi")
        if (fajr.isEmpty() || isha.isEmpty()) return null

        val hijriObj = dayObj.optJSONObject("hijri_date")
        val hijriDate = if (hijriObj != null) {
            val hDay = hijriObj.opt("day")?.toString() ?: ""
            val hMonth = hijriObj.optString("month_name")
            val hYear = hijriObj.opt("year")?.toString() ?: ""
            listOf(hDay, hMonth, hYear).filter { it.isNotEmpty() }.joinToString(" ")
                .let { if (it.isNotEmpty()) "$it AH" else "" }
        } else {
            ""
        }

        val dateCal = Calendar.getInstance().apply {
            set(year, month - 1, day, 0, 0, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val gregorian = String.format(Locale.US, "%02d.%02d.%04d", day, month, year)
        val prayers = buildPrayerList(year, month, day, fajr, sunrise, dhuhr, asr, maghrib, isha)
            ?: return null

        return ParsedDay(dateCal.timeInMillis, gregorian, hijriDate, prayers)
    }

    private fun fetchAlAdhanDays(
        city: String,
        country: String,
        lat: Double?,
        lon: Double?,
        methodId: Int,
        asrSchool: Int = 0,
        highLatRule: Int = 0
    ): List<ParsedDay>? {
        val cal = Calendar.getInstance()
        val year = cal.get(Calendar.YEAR)
        val month = cal.get(Calendar.MONTH) + 1
        val todayDay = cal.get(Calendar.DAY_OF_MONTH)

        val extra = buildString {
            append("&school=").append(if (asrSchool == 1) 1 else 0)
            if (highLatRule in 1..3) {
                append("&latitudeAdjustmentMethod=").append(highLatRule)
            }
        }

        val url = if (lat != null && lon != null) {
            String.format(
                Locale.US,
                "https://api.aladhan.com/v1/calendar/%d/%d?latitude=%.3f&longitude=%.3f&method=%d%s",
                year, month, lat, lon, methodId, extra
            )
        } else {
            val encCity = URLEncoder.encode(city, "UTF-8")
            val encCountry = URLEncoder.encode(country, "UTF-8")
            "https://api.aladhan.com/v1/calendarByCity/$year/$month?city=$encCity&country=$encCountry&method=$methodId$extra"
        }

        val json = httpGetJson(url) ?: return null
        val data = json.optJSONArray("data") ?: return null
        val result = mutableListOf<ParsedDay>()
        for (i in 0 until data.length()) {
            val entry = data.optJSONObject(i) ?: continue
            val timings = entry.optJSONObject("timings") ?: continue
            val dateObj = entry.optJSONObject("date") ?: continue
            val gregObj = dateObj.optJSONObject("gregorian")
            val dayNum = gregObj?.optString("day")?.toIntOrNull() ?: (i + 1)
            if (dayNum < todayDay) continue

            val hijriObj = dateObj.optJSONObject("hijri")
            val hijriDate = if (hijriObj != null) {
                val hDay = hijriObj.optString("day")
                val hMonth = hijriObj.optJSONObject("month")?.optString("en") ?: ""
                val hYear = hijriObj.optString("year")
                listOf(hDay, hMonth, hYear).filter { it.isNotEmpty() }.joinToString(" ")
                    .let { if (it.isNotEmpty()) "$it AH" else "" }
            } else {
                ""
            }

            val prayers = buildPrayerList(
                year, month, dayNum,
                timings.optString("Fajr"),
                timings.optString("Sunrise"),
                timings.optString("Dhuhr"),
                timings.optString("Asr"),
                timings.optString("Maghrib"),
                timings.optString("Isha")
            ) ?: continue

            val dateCal = Calendar.getInstance().apply {
                set(year, month - 1, dayNum, 0, 0, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val gregorian = String.format(Locale.US, "%02d.%02d.%04d", dayNum, month, year)
            result.add(ParsedDay(dateCal.timeInMillis, gregorian, hijriDate, prayers))
        }
        return result.ifEmpty { null }
    }

    private fun buildPrayerList(
        year: Int,
        month: Int,
        day: Int,
        fajr: String,
        sunrise: String,
        dhuhr: String,
        asr: String,
        maghrib: String,
        isha: String
    ): List<ParsedPrayer>? {
        val defs = listOf(
            Triple("fajr", "Fajr", "İmsak" to "الفجر") to fajr,
            Triple("sunrise", "Sunrise", "Güneş" to "الشروق") to sunrise,
            Triple("dhuhr", "Dhuhr", "Öğle" to "الظهر") to dhuhr,
            Triple("asr", "Asr", "İkindi" to "العصر") to asr,
            Triple("maghrib", "Maghrib", "Akşam" to "المغرب") to maghrib,
            Triple("isha", "Isha", "Yatsı" to "العشاء") to isha
        )
        val list = mutableListOf<ParsedPrayer>()
        for ((meta, rawTime) in defs) {
            val clean = rawTime.trim().substringBefore(' ')
            val hm = clean.split(":")
            if (hm.size < 2) return null
            val h = hm[0].toIntOrNull() ?: return null
            val m = hm[1].toIntOrNull() ?: return null
            val cal = Calendar.getInstance().apply {
                set(year, month - 1, day, h, m, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val formatted = String.format(Locale.US, "%02d:%02d", h, m)
            list.add(
                ParsedPrayer(
                    id = meta.first,
                    englishName = meta.second,
                    turkishName = meta.third.first,
                    arabicName = meta.third.second,
                    time = formatted,
                    timestamp = cal.timeInMillis
                )
            )
        }
        return list
    }

    private fun persistToFlutterCache(
        prefs: android.content.SharedPreferences,
        city: String,
        country: String,
        methodId: Int,
        days: List<ParsedDay>
    ) {
        val daysArray = JSONArray()
        for (day in days) {
            val itemsArray = JSONArray()
            for (p in day.prayers) {
                itemsArray.put(
                    JSONObject()
                        .put("type", p.englishName)
                        .put("time", p.time)
                        .put("timestamp", p.timestamp)
                )
            }
            daysArray.put(
                JSONObject()
                    .put("city", city)
                    .put("country", country)
                    .put("method", methodId)
                    .put("hijriDate", day.hijriDate)
                    .put("gregorianDate", day.gregorianDate)
                    .put("date", day.dateStartMs)
                    .put("items", itemsArray)
            )
        }
        val weeklyJson = JSONObject()
            .put("city", city)
            .put("country", country)
            .put("method", methodId)
            .put("days", daysArray)

        val editor = prefs.edit()
            .putString("flutter.minar_cached_weekly_schedule", weeklyJson.toString())
        if (daysArray.length() > 0) {
            editor.putString("flutter.minar_cached_schedule", daysArray.getJSONObject(0).toString())
        }
        editor.apply()
    }

    private suspend fun updateHomeWidgetPayload(days: List<ParsedDay>) {
        val widgetPrefs = applicationContext.getSharedPreferences(HOME_WIDGET_PREFS, Context.MODE_PRIVATE)
        val raw = widgetPrefs.getString("minar_widget_data", null) ?: return
        val existing = JSONObject(raw)
        val daysJson = JSONArray()
        for (day in days.take(8)) {
            val prayersJson = JSONArray()
            for (p in day.prayers) {
                prayersJson.put(
                    JSONObject()
                        .put("id", p.id)
                        .put("tr", p.turkishName)
                        .put("en", p.englishName)
                        .put("ar", p.arabicName)
                        .put("time", p.time)
                        .put("timestamp", p.timestamp)
                )
            }
            daysJson.put(
                JSONObject()
                    .put("date", day.dateStartMs)
                    .put("gregorianDate", day.gregorianDate)
                    .put("hijriDate", day.hijriDate)
                    .put("prayers", prayersJson)
            )
        }
        existing.put("days", daysJson)
        if (days.isNotEmpty()) {
            existing.put("gregorianDate", days.first().gregorianDate)
            existing.put("hijriDate", days.first().hijriDate)
        }
        widgetPrefs.edit().putString("minar_widget_data", existing.toString()).apply()

        if (WidgetUpdateScheduler.isProviderPlaced(applicationContext, HeroWidgetReceiver::class.java)) {
            HeroWidget().updateAll(applicationContext)
        }
        if (WidgetUpdateScheduler.isProviderPlaced(applicationContext, TimelineWidgetReceiver::class.java)) {
            TimelineWidget().updateAll(applicationContext)
        }
        if (WidgetUpdateScheduler.isProviderPlaced(applicationContext, DashboardWidgetReceiver::class.java)) {
            DashboardWidget().updateAll(applicationContext)
        }
        if (WidgetUpdateScheduler.isProviderPlaced(applicationContext, ArcWidgetReceiver::class.java)) {
            ArcWidget().updateAll(applicationContext)
        }
        if (WidgetUpdateScheduler.isProviderPlaced(applicationContext, PillWidgetReceiver::class.java)) {
            PillWidget().updateAll(applicationContext)
        }
    }

    private fun updatePinnedNotificationPayload(days: List<ParsedDay>) {
        if (!PinnedNotificationHandler.isEnabled(applicationContext)) return
        val pinnedPrefs = applicationContext.getSharedPreferences("minar_pinned_prefs", Context.MODE_PRIVATE)
        val raw = pinnedPrefs.getString("data", null) ?: return
        val existing = JSONObject(raw)
        val daysJson = JSONArray()
        days.take(8).forEachIndexed { dayIndex, day ->
            val prayersJson = JSONArray()
            day.prayers.forEachIndexed { pIndex, p ->
                prayersJson.put(
                    JSONObject()
                        .put("tr", p.turkishName)
                        .put("en", p.englishName)
                        .put("ar", p.arabicName)
                        .put("time", p.time)
                        .put("timestamp", p.timestamp)
                        .put("alertId", dayIndex * 10 + pIndex)
                )
            }
            daysJson.put(
                JSONObject()
                    .put("date", day.dateStartMs)
                    .put("hijriDate", day.hijriDate)
                    .put("prayers", prayersJson)
            )
        }
        existing.put("days", daysJson)
        PinnedNotificationHandler.saveAndPost(applicationContext, existing, enable = false)
    }

    private fun parseCachedWeeklyDays(rawWeekly: String?, startOfToday: Long): List<ParsedDay> {
        if (rawWeekly.isNullOrEmpty()) return emptyList()
        return try {
            val json = JSONObject(rawWeekly)
            val daysArray = json.optJSONArray("days") ?: return emptyList()
            val result = mutableListOf<ParsedDay>()
            for (i in 0 until daysArray.length()) {
                val dayObj = daysArray.optJSONObject(i) ?: continue
                val dateMs = dayObj.optLong("date", 0L)
                if (dateMs < startOfToday) continue
                val itemsArray = dayObj.optJSONArray("items") ?: continue
                val prayers = mutableListOf<ParsedPrayer>()
                for (j in 0 until itemsArray.length()) {
                    val item = itemsArray.optJSONObject(j) ?: continue
                    val typeName = item.optString("type").lowercase(Locale.US)
                    val meta = when (typeName) {
                        "fajr", "imsak" -> Triple("fajr", "Fajr", "İmsak" to "الفجر")
                        "sunrise", "gunes", "güneş" -> Triple("sunrise", "Sunrise", "Güneş" to "الشروق")
                        "dhuhr", "ogle", "öğle" -> Triple("dhuhr", "Dhuhr", "Öğle" to "الظهر")
                        "asr", "ikindi" -> Triple("asr", "Asr", "İkindi" to "العصر")
                        "maghrib", "aksam", "akşam" -> Triple("maghrib", "Maghrib", "Akşam" to "المغرب")
                        else -> Triple("isha", "Isha", "Yatsı" to "العشاء")
                    }
                    val time = item.optString("time")
                    val timestamp = item.optLong("timestamp", 0L)
                    if (time.isEmpty() || timestamp <= 0L) continue
                    prayers.add(
                        ParsedPrayer(
                            id = meta.first,
                            englishName = meta.second,
                            turkishName = meta.third.first,
                            arabicName = meta.third.second,
                            time = time,
                            timestamp = timestamp,
                        )
                    )
                }
                if (prayers.isNotEmpty()) {
                    result.add(
                        ParsedDay(
                            dateStartMs = dateMs,
                            gregorianDate = dayObj.optString("gregorianDate"),
                            hijriDate = dayObj.optString("hijriDate"),
                            prayers = prayers,
                        )
                    )
                }
            }
            result
        } catch (error: Exception) {
            Log.w(TAG, "Failed parsing cached weekly schedule", error)
            emptyList()
        }
    }

    private fun rescheduleNativeAlarms(
        prefs: android.content.SharedPreferences,
        adjustedDays: List<ParsedDay>,
        nowMs: Long,
        methodId: Int,
    ) {
        val notificationsEnabled = prefs.getBoolean("flutter.minar_notifications", true)
        if (!notificationsEnabled) {
            MinarScheduledNotificationAccess.replaceAllPrayerAlerts(applicationContext, emptyList())
        } else {
            val language = prefs.getString("flutter.minar_app_language", "en") ?: "en"
            val useTurkish = if (prefs.contains("flutter.minar_use_turkish")) {
                prefs.getBoolean("flutter.minar_use_turkish", false)
            } else {
                language == "tr" || methodId == 13
            }
            val rawPreMinutes = readFlutterInt(prefs, "flutter.minar_pre_prayer_minutes", 0)
            val prePrayerMinutes = if (rawPreMinutes in VALID_PRE_PRAYER_OFFSETS) rawPreMinutes else 0
            val enabledPrayers = mapOf(
                "fajr" to prefs.getBoolean("flutter.minar_alert_fajr", true),
                "sunrise" to prefs.getBoolean("flutter.minar_alert_sunrise", false),
                "dhuhr" to prefs.getBoolean("flutter.minar_alert_dhuhr", true),
                "asr" to prefs.getBoolean("flutter.minar_alert_asr", true),
                "maghrib" to prefs.getBoolean("flutter.minar_alert_maghrib", true),
                "isha" to prefs.getBoolean("flutter.minar_alert_isha", true),
            )
            val mutedEpochMs = PinnedNotificationHandler.mutedEpoch(applicationContext)
                .takeIf { it > 0L }
            val canExact = MinarScheduledNotificationAccess.canScheduleExact(applicationContext)
            val alerts = buildNativePrayerAlerts(
                days = adjustedDays,
                nowMs = nowMs,
                zoneId = ZoneId.systemDefault(),
                canExact = canExact,
                language = language,
                useTurkish = useTurkish,
                enabledPrayers = enabledPrayers,
                prePrayerMinutes = prePrayerMinutes,
                mutedEpochMs = mutedEpochMs,
            )
            MinarScheduledNotificationAccess.replaceAllPrayerAlerts(applicationContext, alerts)
        }

        val widgetTimes = buildWidgetTransitionTimes(adjustedDays, nowMs)
        WidgetUpdateScheduler.schedule(applicationContext, widgetTimes)
    }
}
