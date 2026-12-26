package com.minar.app

import kotlin.math.abs
import kotlin.math.ceil

internal const val MAX_REFRESH_RETRY_ATTEMPTS = 3

internal fun shouldRetryBackgroundRefresh(runAttemptCount: Int): Boolean =
    runAttemptCount < MAX_REFRESH_RETRY_ATTEMPTS

internal fun binarySearchFitSize(
    preferred: Float,
    maxWidthPx: Float,
    minSize: Float = 6f,
    step: Float = 0.5f,
    measureWidthPx: (Float) -> Float,
): Float {
    if (preferred <= minSize) return preferred
    val targetWidth = maxWidthPx.coerceAtLeast(0f)
    if (measureWidthPx(preferred) <= targetWidth) return preferred
    val maxSteps = ceil(((preferred - minSize) / step).toDouble()).toInt().coerceAtLeast(0)
    var lo = 1
    var hi = maxSteps
    while (lo < hi) {
        val mid = (lo + hi) ushr 1
        val candidate = preferred - mid * step
        if (candidate <= minSize || measureWidthPx(candidate) <= targetWidth) {
            hi = mid
        } else {
            lo = mid + 1
        }
    }
    return preferred - lo * step
}

internal fun angularDiffDeg(a: Float, b: Float): Float {
    val raw = abs(a - b) % 360f
    return if (raw > 180f) 360f - raw else raw
}

internal fun shouldEmitCompassReading(
    lastHeading: Float?,
    nextHeading: Float,
    lastTiltDeg: Double,
    nextTiltDeg: Double,
    lastAccuracy: Int,
    nextAccuracy: Int,
    lastInterference: Boolean,
    nextInterference: Boolean,
    headingDeadbandDeg: Float = 0.25f,
    tiltDeadbandDeg: Double = 1.0,
): Boolean {
    if (lastHeading == null) return true
    if (lastAccuracy != nextAccuracy) return true
    if (lastInterference != nextInterference) return true
    if (angularDiffDeg(lastHeading, nextHeading) >= headingDeadbandDeg) return true
    if (abs(nextTiltDeg - lastTiltDeg) >= tiltDeadbandDeg) return true
    return false
}
