package com.minar.app.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PinnedNotificationBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        PinnedNotificationHandler.receive(context, intent)
    }
}
