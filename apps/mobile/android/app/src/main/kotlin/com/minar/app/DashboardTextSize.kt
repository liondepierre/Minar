package com.minar.app

internal fun dashboardScheduleTextSize(heightDp: Float, requestedScale: Float, fontScale: Float): Float {
    val availablePerRow = (heightDp - 28f) / 6f
    val fittedSize = ((availablePerRow - 4f) / (1.25f * fontScale)).coerceAtLeast(6f)
    return minOf(13f * requestedScale, fittedSize)
}
