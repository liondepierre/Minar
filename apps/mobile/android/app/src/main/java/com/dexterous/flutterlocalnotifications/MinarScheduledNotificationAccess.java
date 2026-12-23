package com.dexterous.flutterlocalnotifications;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

public final class MinarScheduledNotificationAccess {
  private MinarScheduledNotificationAccess() {}

  public static void cancel(Context context, int id) {
    cancelPendingAlarm(context, id);
    FlutterLocalNotificationsPlugin.removeNotificationFromCache(context, id);
  }

  static void cancelPendingAlarm(Context context, int id) {
    Intent intent = new Intent(context, ScheduledNotificationReceiver.class);
    int flags = PendingIntent.FLAG_NO_CREATE;
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) flags |= PendingIntent.FLAG_IMMUTABLE;
    PendingIntent pending = PendingIntent.getBroadcast(context, id, intent, flags);
    if (pending != null) {
      ((AlarmManager) context.getSystemService(Context.ALARM_SERVICE)).cancel(pending);
      pending.cancel();
    }
  }
}
