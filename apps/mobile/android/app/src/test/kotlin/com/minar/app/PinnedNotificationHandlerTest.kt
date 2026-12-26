package com.minar.app

import com.minar.app.notifications.PinnedNotificationHandler
import com.minar.app.notifications.PinnedNotificationHandler.Day
import com.minar.app.notifications.PinnedNotificationHandler.Prayer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class PinnedNotificationHandlerTest {
    private fun epochAt(tz: TimeZone, year: Int, month: Int, day: Int, hour: Int, minute: Int): Long =
        Calendar.getInstance(tz).apply {
            clear()
            set(year, month - 1, day, hour, minute, 0)
        }.timeInMillis

    @Test
    fun matchesLocalYearMonthDayAcrossTimezoneAndDstBoundary() {
        val copenhagen = TimeZone.getTimeZone("Europe/Copenhagen")
        // Spring-forward Sunday in Copenhagen: 2026-03-29 01:30 CET (UTC+1) -> 00:30 UTC
        val now = epochAt(copenhagen, 2026, 3, 29, 1, 30)
        val dayUtc = epochAt(TimeZone.getTimeZone("UTC"), 2026, 3, 28, 23, 30) // 2026-03-29 00:30 CET locally
        val fajr = Prayer(epochAt(copenhagen, 2026, 3, 29, 5, 10), "İmsak", "Fajr", "الفجر", "05:10", 1)
        val dhuhr = Prayer(epochAt(copenhagen, 2026, 3, 29, 13, 15), "Öğle", "Dhuhr", "الظهر", "13:15", 2)
        val yesterday = Day(
            epochAt(copenhagen, 2026, 3, 28, 0, 0),
            "9 Shawwal",
            listOf(Prayer(epochAt(copenhagen, 2026, 3, 28, 18, 40), "Akşam", "Maghrib", "المغرب", "18:40", 0))
        )
        val today = Day(dayUtc, "10 Shawwal", listOf(fajr, dhuhr))

        val snap = PinnedNotificationHandler.selectPinnedSnapshot(
            days = listOf(yesterday, today),
            now = now,
            timeZone = copenhagen,
        )

        assertNotNull(snap.today)
        assertEquals("10 Shawwal", snap.today?.hijri)
        assertEquals(fajr.timestamp, snap.next?.timestamp)
        assertEquals(today.date, snap.scheduleDay?.date)
    }

    @Test
    fun fallsBackToNextPrayerDayWhenTodayIsMissing() {
        val utc = TimeZone.getTimeZone("UTC")
        val now = epochAt(utc, 2026, 5, 10, 12, 0)
        val nextPrayer = Prayer(epochAt(utc, 2026, 5, 11, 4, 30), "İmsak", "Fajr", "الفجر", "04:30", 10)
        val tomorrow = Day(epochAt(utc, 2026, 5, 11, 0, 0), "24 Dhu al-Qa'dah", listOf(nextPrayer))

        val snap = PinnedNotificationHandler.selectPinnedSnapshot(
            days = listOf(tomorrow),
            now = now,
            timeZone = utc,
        )

        assertNull(snap.today)
        assertNotNull(snap.next)
        assertEquals(nextPrayer.timestamp, snap.next?.timestamp)
        assertEquals(tomorrow.date, snap.scheduleDay?.date)
    }
}
