package com.minar.app.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import androidx.core.app.NotificationManagerCompat

class PinnedNotificationDismissReceiver : BroadcastReceiver() {
    companion object {
        internal const val MIN_REPOST_INTERVAL_MS = 500L

        @Volatile
        private var lastRepostMs = 0L

        internal fun shouldRepostOnDismiss(
            sdkInt: Int,
            action: String?,
            isEnabled: Boolean,
            notificationsEnabled: Boolean,
            nowMs: Long,
            lastRepostMs: Long,
        ): Boolean {
            if (sdkInt >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return false
            if (action != PinnedNotificationHandler.SWIPED) return false
            if (!isEnabled || !notificationsEnabled) return false
            if (lastRepostMs > 0L && nowMs - lastRepostMs < MIN_REPOST_INTERVAL_MS) return false
            return true
        }
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == PinnedNotificationHandler.UNPIN) {
            PinnedNotificationHandler.receive(context, intent)
            return
        }
        val nowMs = SystemClock.elapsedRealtime()
        val enabled = PinnedNotificationHandler.isEnabled(context)
        val notificationsEnabled = NotificationManagerCompat.from(context).areNotificationsEnabled()
        if (!shouldRepostOnDismiss(
                sdkInt = Build.VERSION.SDK_INT,
                action = action,
                isEnabled = enabled,
                notificationsEnabled = notificationsEnabled,
                nowMs = nowMs,
                lastRepostMs = lastRepostMs,
            )
        ) {
            return
        }
        // Record timestamp synchronously before reposting so rapid swipes cannot loop.
        lastRepostMs = nowMs
        PinnedNotificationHandler.receive(context, intent)
    }
}
