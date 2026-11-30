package com.minar.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.minar.app.notifications.PinnedNotificationHandler

class PinnedNotificationRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        PinnedNotificationHandler.receive(context, intent)
    }
}
