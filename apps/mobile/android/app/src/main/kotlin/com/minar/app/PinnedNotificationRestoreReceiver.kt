package com.minar.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PinnedNotificationRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        MainActivity.lastPinned?.let { (label, time, remaining) ->
            MainActivity.postPinnedNotification(context, label, time, remaining)
        }
    }
}
