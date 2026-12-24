package com.minar.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class DashboardTextSizeTest {
    @Test
    fun standardTextUsesAvailableSpace() {
        assertEquals(13f, dashboardScheduleTextSize(200f, 1f, 1f), 0.01f)
        assertEquals(18.2f, dashboardScheduleTextSize(200f, 1.4f, 1f), 0.01f)
    }

    @Test
    fun compactWidgetsFitSixRowsAtLargerSystemFontSizes() {
        val height = 120f
        val systemScale = 1.3f
        val size = dashboardScheduleTextSize(height, 1.6f, systemScale)
        assertTrue(size < 13f * 1.6f)
        assertTrue(6f * (size * systemScale * 1.25f + 4f) <= height - 28f + 0.01f)
    }
}
