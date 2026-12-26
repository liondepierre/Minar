package com.minar.app

import com.minar.app.notifications.PinnedNotificationDismissReceiver
import com.minar.app.notifications.PinnedNotificationHandler
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PinnedNotificationDismissReceiverTest {
    @Test
    fun api34PlusSuppressesSwipeRepost() {
        assertFalse(
            PinnedNotificationDismissReceiver.shouldRepostOnDismiss(
                sdkInt = 34,
                action = PinnedNotificationHandler.SWIPED,
                isEnabled = true,
                notificationsEnabled = true,
                nowMs = 10_000L,
                lastRepostMs = 0L,
            )
        )
        assertFalse(
            PinnedNotificationDismissReceiver.shouldRepostOnDismiss(
                sdkInt = 36,
                action = PinnedNotificationHandler.SWIPED,
                isEnabled = true,
                notificationsEnabled = true,
                nowMs = 10_000L,
                lastRepostMs = 0L,
            )
        )
    }

    @Test
    fun preApi34AllowsRepostOutsideCooldownAndBlocksRapidLoop() {
        assertTrue(
            PinnedNotificationDismissReceiver.shouldRepostOnDismiss(
                sdkInt = 33,
                action = PinnedNotificationHandler.SWIPED,
                isEnabled = true,
                notificationsEnabled = true,
                nowMs = 1_000L,
                lastRepostMs = 0L,
            )
        )
        assertFalse(
            PinnedNotificationDismissReceiver.shouldRepostOnDismiss(
                sdkInt = 33,
                action = PinnedNotificationHandler.SWIPED,
                isEnabled = true,
                notificationsEnabled = true,
                nowMs = 1_400L,
                lastRepostMs = 1_000L,
            )
        )
        assertTrue(
            PinnedNotificationDismissReceiver.shouldRepostOnDismiss(
                sdkInt = 33,
                action = PinnedNotificationHandler.SWIPED,
                isEnabled = true,
                notificationsEnabled = true,
                nowMs = 1_500L,
                lastRepostMs = 1_000L,
            )
        )
    }
}
