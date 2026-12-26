package com.dexterous.flutterlocalnotifications;

import android.app.AlarmManager;
import android.content.Context;
import android.content.Intent;
import android.util.Log;
import com.dexterous.flutterlocalnotifications.models.NotificationDetails;
import java.time.DateTimeException;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Iterator;

public class MinarNotificationBootReceiver extends ScheduledNotificationBootReceiver {
  private static final String TAG = "MinarNotificationBoot";
  static final String ACTION_QUICKBOOT_POWERON = "android.intent.action.QUICKBOOT_POWERON";
  static final String ACTION_HTC_QUICKBOOT_POWERON = "com.htc.intent.action.QUICKBOOT_POWERON";

  @Override
  public void onReceive(Context context, Intent intent) {
    if (intent == null || !isSupportedAction(intent.getAction())) {
      return;
    }
    try {
      MinarScheduledNotificationAccess.rescheduleCachedSafely(context);
    } catch (RuntimeException error) {
      Log.e(TAG, "Could not safely restore scheduled notifications", error);
    }
  }

  static boolean isSupportedAction(String action) {
    return Intent.ACTION_BOOT_COMPLETED.equals(action)
        || Intent.ACTION_MY_PACKAGE_REPLACED.equals(action)
        || ACTION_QUICKBOOT_POWERON.equals(action)
        || ACTION_HTC_QUICKBOOT_POWERON.equals(action)
        || Intent.ACTION_TIME_CHANGED.equals(action)
        || Intent.ACTION_TIMEZONE_CHANGED.equals(action)
        || AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED.equals(action);
  }

  static ArrayList<Integer> pruneInvalidOrExpiredPrayerAlerts(
      ArrayList<NotificationDetails> notifications, Instant now) {
    ArrayList<Integer> removedIds = new ArrayList<>();
    if (notifications == null) return removedIds;
    for (Iterator<NotificationDetails> it = notifications.iterator(); it.hasNext(); ) {
      NotificationDetails notification = it.next();
      if (!MinarScheduledNotificationAccess.isNonRepeatingPrayerAlert(notification)) {
        continue;
      }
      try {
        if (isExpiredPrayerAlert(notification, now)) {
          removedIds.add(notification.id);
          it.remove();
        }
      } catch (DateTimeException error) {
        safeLogError("Removing corrupt prayer alert id=" + notification.id, error);
        removedIds.add(notification.id);
        it.remove();
      }
    }
    return removedIds;
  }

  private static void safeLogError(String message, Throwable error) {
    try {
      Log.e(TAG, message, error);
    } catch (RuntimeException ignored) {
      // Plain JVM unit tests do not mock android.util.Log.
    }
  }

  static boolean isExpiredPrayerAlert(NotificationDetails notification, Instant now) {
    if (!MinarScheduledNotificationAccess.isNonRepeatingPrayerAlert(notification)) {
      return false;
    }
    Instant scheduled = MinarScheduledNotificationAccess.scheduledInstant(notification);
    if (scheduled == null) return false;
    return !scheduled.isAfter(now);
  }
}
