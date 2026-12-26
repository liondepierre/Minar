package com.minar.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WidgetMathTest {
    private fun linearFitSize(
        preferred: Float,
        maxWidthPx: Float,
        minSize: Float = 6f,
        step: Float = 0.5f,
        measureWidthPx: (Float) -> Float,
    ): Float {
        var size = preferred
        while (size > minSize) {
            if (measureWidthPx(size) <= maxWidthPx.coerceAtLeast(0f)) break
            size -= step
        }
        return size
    }

    @Test
    fun binarySearchFitSizeMatchesLinearScan() {
        val preferredValues = listOf(5f, 6f, 9.5f, 12f, 19f, 26f, 27.3f)
        val widths = listOf(-10f, 0f, 20f, 55f, 100f, 145f, 250f, 1000f)
        for (preferred in preferredValues) {
            for (maxWidth in widths) {
                val measure: (Float) -> Float = { size -> size * 10.5f }
                val expected = linearFitSize(preferred, maxWidth, measureWidthPx = measure)
                val actual = binarySearchFitSize(preferred, maxWidth, measureWidthPx = measure)
                assertEquals(
                    "Mismatch for preferred=$preferred maxWidth=$maxWidth",
                    expected,
                    actual,
                    0.0001f
                )
            }
        }
    }

    @Test
    fun retryCapStopsAfterThreeAttempts() {
        assertTrue(shouldRetryBackgroundRefresh(0))
        assertTrue(shouldRetryBackgroundRefresh(1))
        assertTrue(shouldRetryBackgroundRefresh(2))
        assertFalse(shouldRetryBackgroundRefresh(3))
        assertFalse(shouldRetryBackgroundRefresh(4))
    }

    @Test
    fun compassWrapAroundAndDeadbandSuppression() {
        assertEquals(2f, angularDiffDeg(359f, 1f), 0.0001f)
        assertEquals(2f, angularDiffDeg(1f, 359f), 0.0001f)
        assertEquals(0.2f, angularDiffDeg(359.9f, 0.1f), 0.0001f)
        assertEquals(180f, angularDiffDeg(0f, 180f), 0.0001f)

        // First reading always emits.
        assertTrue(
            shouldEmitCompassReading(
                lastHeading = null,
                nextHeading = 10f,
                lastTiltDeg = 0.0,
                nextTiltDeg = 0.0,
                lastAccuracy = -1,
                nextAccuracy = 3,
                lastInterference = false,
                nextInterference = false,
            )
        )

        // Small wrap-around jitter (< 0.25°) with tiny tilt change (< 1°) is suppressed.
        assertFalse(
            shouldEmitCompassReading(
                lastHeading = 359.9f,
                nextHeading = 0.1f,
                lastTiltDeg = 12.0,
                nextTiltDeg = 12.8,
                lastAccuracy = 3,
                nextAccuracy = 3,
                lastInterference = false,
                nextInterference = false,
            )
        )

        // Wrap-around change >= 0.25° emits.
        assertTrue(
            shouldEmitCompassReading(
                lastHeading = 359.8f,
                nextHeading = 0.1f,
                lastTiltDeg = 12.0,
                nextTiltDeg = 12.0,
                lastAccuracy = 3,
                nextAccuracy = 3,
                lastInterference = false,
                nextInterference = false,
            )
        )

        // Tilt change >= 1.0° emits even if heading is identical.
        assertTrue(
            shouldEmitCompassReading(
                lastHeading = 90f,
                nextHeading = 90f,
                lastTiltDeg = 10.0,
                nextTiltDeg = 11.0,
                lastAccuracy = 3,
                nextAccuracy = 3,
                lastInterference = false,
                nextInterference = false,
            )
        )

        // Accuracy or interference change emits immediately.
        assertTrue(
            shouldEmitCompassReading(
                lastHeading = 90f,
                nextHeading = 90f,
                lastTiltDeg = 10.0,
                nextTiltDeg = 10.0,
                lastAccuracy = 3,
                nextAccuracy = 1,
                lastInterference = false,
                nextInterference = false,
            )
        )
        assertTrue(
            shouldEmitCompassReading(
                lastHeading = 90f,
                nextHeading = 90f,
                lastTiltDeg = 10.0,
                nextTiltDeg = 10.0,
                lastAccuracy = 3,
                nextAccuracy = 3,
                lastInterference = false,
                nextInterference = true,
            )
        )

        // Negative wrap-around and exact deadband boundaries.
        assertEquals(2f, angularDiffDeg(-1f, 1f), 0.0001f)
        assertFalse(
            shouldEmitCompassReading(
                lastHeading = 90f,
                nextHeading = 90.24f,
                lastTiltDeg = 10.0,
                nextTiltDeg = 10.99,
                lastAccuracy = 3,
                nextAccuracy = 3,
                lastInterference = false,
                nextInterference = false,
            )
        )
        assertTrue(
            shouldEmitCompassReading(
                lastHeading = 90f,
                nextHeading = 90.25f,
                lastTiltDeg = 10.0,
                nextTiltDeg = 10.0,
                lastAccuracy = 3,
                nextAccuracy = 3,
                lastInterference = false,
                nextInterference = false,
            )
        )
    }
}
