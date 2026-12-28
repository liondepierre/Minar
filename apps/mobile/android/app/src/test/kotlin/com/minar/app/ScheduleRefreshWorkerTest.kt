package com.minar.app

import com.dexterous.flutterlocalnotifications.MinarScheduledNotificationAccess
import com.dexterous.flutterlocalnotifications.models.ScheduleMode
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant
import java.time.ZoneId

class ScheduleRefreshWorkerTest {
    @Test
    fun buildsUpToEightDaysRespectingPreferencesMutedEpochAndPreReminder() {
        val zone = ZoneId.of("UTC")
        val nowMs = Instant.parse("2026-12-26T00:00:00Z").toEpochMilli()
        val days = (0 until 10).map { dayOffset ->
            val fajrMs = Instant.parse("2026-12-26T05:00:00Z").toEpochMilli() +
                dayOffset * 86_400_000L
            val sunriseMs = fajrMs + 90 * 60_000L
            val dhuhrMs = fajrMs + 7 * 3_600_000L
            ScheduleRefreshWorker.ParsedDay(
                dateStartMs = nowMs + dayOffset * 86_400_000L,
                gregorianDate = "26.12.2026",
                hijriDate = "16 Rajab 1448 AH",
                prayers = listOf(
                    ScheduleRefreshWorker.ParsedPrayer("fajr", "Fajr", "İmsak", "الفجر", "05:00", fajrMs),
                    ScheduleRefreshWorker.ParsedPrayer("sunrise", "Sunrise", "Güneş", "الشروق", "06:30", sunriseMs),
                    ScheduleRefreshWorker.ParsedPrayer("dhuhr", "Dhuhr", "Öğle", "الظهر", "12:00", dhuhrMs),
                ),
            )
        }
        val mutedFajrDay0 = days[0].prayers[0].timestamp

        val alerts = ScheduleRefreshWorker.buildNativePrayerAlerts(
            days = days,
            nowMs = nowMs,
            zoneId = zone,
            canExact = false,
            language = "en",
            useTurkish = false,
            enabledPrayers = mapOf("fajr" to true, "sunrise" to false, "dhuhr" to true),
            prePrayerMinutes = 15,
            mutedEpochMs = mutedFajrDay0,
        )

        // 8 days * (2 enabled prayers * 2 [main + pre]) = 32, minus 2 for muted day 0 fajr.
        assertEquals(30, alerts.size)
        assertTrue(alerts.none { it.id == 0 || it.id == 200 })
        assertTrue(alerts.all { it.scheduleMode == ScheduleMode.inexactAllowWhileIdle })
        assertTrue(alerts.all { it.id in 0..79 || it.id in 200..279 })

        val gson = MinarScheduledNotificationAccess.buildGson()
        val roundTripped = gson.fromJson(gson.toJson(alerts.first()), alerts.first()::class.java)
        assertEquals(alerts.first().id, roundTripped.id)
        assertEquals(alerts.first().scheduledDateTime, roundTripped.scheduledDateTime)
        assertEquals(alerts.first().payload, roundTripped.payload)
    }

    @Test
    fun matchesDiyanetDistrictsByCountryIdAndNeverGuessesFirstEntry() {
        val countries = mapOf(
            "2" to "TÜRKİYE",
            "13" to "ALMANYA",
            "15" to "INGILTERE",
            "26" to "DANIMARKA",
            "33" to "ABD",
            "52" to "KANADA",
        )
        val londonResults = listOf(
            ScheduleRefreshWorker.DistrictCandidate(id = "9103", name = "LONDON", nameEn = "LONDON", countryId = "52"),
            ScheduleRefreshWorker.DistrictCandidate(id = "8928", name = "LONDON ", nameEn = "LONDON ", countryId = "33"),
            ScheduleRefreshWorker.DistrictCandidate(id = "14096", name = "LONDRA", nameEn = "LONDON", countryId = "15"),
        )

        assertEquals(
            "14096",
            ScheduleRefreshWorker.pickMatchingDistrictId(
                candidates = londonResults,
                targetNames = setOf("london"),
                expectedCountry = "United Kingdom",
                expectedRegion = null,
                countryNameById = countries,
            )
        )
        assertEquals(
            "9103",
            ScheduleRefreshWorker.pickMatchingDistrictId(
                candidates = londonResults,
                targetNames = setOf("london"),
                expectedCountry = "Canada",
                expectedRegion = null,
                countryNameById = countries,
            )
        )
        assertNull(
            ScheduleRefreshWorker.pickMatchingDistrictId(
                candidates = londonResults,
                targetNames = setOf("london"),
                expectedCountry = "Germany",
                expectedRegion = null,
                countryNameById = countries,
            )
        )

        val copenhagenResults = listOf(
            ScheduleRefreshWorker.DistrictCandidate(id = "12618", name = "KOPENHAG", nameEn = "KOPENHAGEN", countryId = "26"),
        )
        assertEquals(
            "12618",
            ScheduleRefreshWorker.pickMatchingDistrictId(
                candidates = copenhagenResults,
                targetNames = setOf("copenhagen", "kopenhag"),
                expectedCountry = "Denmark",
                expectedRegion = null,
                countryNameById = countries,
            )
        )

        val springfields = listOf(
            ScheduleRefreshWorker.DistrictCandidate(id = "sp-il", name = "SPRINGFIELD", nameEn = "SPRINGFIELD", countryId = "33", stateId = "10"),
            ScheduleRefreshWorker.DistrictCandidate(id = "sp-mo", name = "SPRINGFIELD", nameEn = "SPRINGFIELD", countryId = "33", stateId = "20"),
        )
        val states = mapOf("10" to "ILLINOIS", "20" to "MISSOURI")
        assertNull(
            ScheduleRefreshWorker.pickMatchingDistrictId(
                candidates = springfields,
                targetNames = setOf("springfield"),
                expectedCountry = "United States",
                expectedRegion = null,
                countryNameById = countries,
                stateNamesByCountry = { states },
            )
        )
        assertEquals(
            "sp-il",
            ScheduleRefreshWorker.pickMatchingDistrictId(
                candidates = springfields,
                targetNames = setOf("springfield"),
                expectedCountry = "United States",
                expectedRegion = "Illinois",
                countryNameById = countries,
                stateNamesByCountry = { states },
            )
        )
    }
}
