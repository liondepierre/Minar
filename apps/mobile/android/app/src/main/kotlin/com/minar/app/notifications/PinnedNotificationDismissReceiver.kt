package com.minar.app.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.core.app.NotificationManagerCompat

class PinnedNotificationDismissReceiver : BroadcastReceiver() {
    companion object {
        private var lastRepost = 0L
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == PinnedNotificationHandler.UNPIN) {
            PinnedNotificationHandler.receive(context, intent)
            return
        }
        if (intent.action != PinnedNotificationHandler.SWIPED ||
            !PinnedNotificationHandler.isEnabled(context) ||
            !NotificationManagerCompat.from(context).areNotificationsEnabled()) return

        val pending = goAsync()
        val delay = (500L - (SystemClock.elapsedRealtime() - lastRepost)).coerceAtLeast(0L)
        Handler(Looper.getMainLooper()).postDelayed({
            try {
                if (PinnedNotificationHandler.isEnabled(context) &&
                    NotificationManagerCompat.from(context).areNotificationsEnabled()) {
                    lastRepost = SystemClock.elapsedRealtime()
                    PinnedNotificationHandler.receive(context, intent)
                }
            } finally {
                pending.finish()
            }
        }, delay)
    }
}
