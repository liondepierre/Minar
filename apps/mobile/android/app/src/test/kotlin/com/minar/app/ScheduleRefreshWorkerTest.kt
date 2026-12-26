package com.minar.app

import com.dexterous.flutterlocalnotifications.MinarScheduledNotificationAccess
import com.dexterous.flutterlocalnotifications.models.ScheduleMode
import org.junit.Assert.assertEquals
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
}
