package com.dexterous.flutterlocalnotifications;

import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.util.Log;
import com.dexterous.flutterlocalnotifications.models.NotificationDetails;
import com.google.gson.Gson;
import com.google.gson.reflect.TypeToken;
import java.lang.reflect.Type;
import java.time.DateTimeException;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Iterator;

public class MinarNotificationBootReceiver extends ScheduledNotificationBootReceiver {
  private static final String TAG = "MinarNotificationBoot";
  private static final String CACHE = "scheduled_notifications";

  @Override
  public void onReceive(Context context, Intent intent) {
    String action = intent.getAction();
    if (!Intent.ACTION_BOOT_COMPLETED.equals(action)
        && !Intent.ACTION_MY_PACKAGE_REPLACED.equals(action)
        && !"android.intent.action.QUICKBOOT_POWERON".equals(action)
        && !"com.htc.intent.action.QUICKBOOT_POWERON".equals(action)) {
      return;
    }

    SharedPreferences prefs = context.getSharedPreferences(CACHE, Context.MODE_PRIVATE);
    String json = prefs.getString(CACHE, null);
    if (json != null) {
      try {
        Gson gson = FlutterLocalNotificationsPlugin.buildGson();
        Type type = new TypeToken<ArrayList<NotificationDetails>>() {}.getType();
        ArrayList<NotificationDetails> notifications = gson.fromJson(json, type);
        if (notifications == null) {
          throw new IllegalStateException("Scheduled notification cache is null");
        }
        ArrayList<Integer> expiredIds = new ArrayList<>();
        Instant now = Instant.now();
        for (Iterator<NotificationDetails> it = notifications.iterator(); it.hasNext(); ) {
          NotificationDetails notification = it.next();
          if (isExpiredPrayerAlert(notification, now)) {
            expiredIds.add(notification.id);
            it.remove();
          }
        }
        if (!expiredIds.isEmpty()) {
          if (!prefs.edit().putString(CACHE, gson.toJson(notifications)).commit()) {
            throw new IllegalStateException("Could not save scheduled notification cache");
          }
          for (int id : expiredIds) {
            MinarScheduledNotificationAccess.cancelPendingAlarm(context, id);
          }
        }
      } catch (RuntimeException error) {
        Log.e(TAG, "Could not safely restore scheduled notifications", error);
        return;
      }
    }
    super.onReceive(context, intent);
  }

  static boolean isExpiredPrayerAlert(NotificationDetails notification, Instant now) {
    if (notification == null || notification.id == null
        || !((notification.id >= 0 && notification.id <= 79)
            || (notification.id >= 200 && notification.id <= 279))
        || notification.repeatInterval != null
        || notification.repeatIntervalMilliseconds != null
        || notification.scheduledNotificationRepeatFrequency != null
        || notification.matchDateTimeComponents != null) {
      return false;
    }
    try {
      Instant scheduled;
      if (notification.scheduledDateTime != null && notification.timeZoneName != null) {
        scheduled = LocalDateTime.parse(notification.scheduledDateTime)
            .atZone(ZoneId.of(notification.timeZoneName)).toInstant();
      } else if (notification.millisecondsSinceEpoch != null) {
        scheduled = Instant.ofEpochMilli(notification.millisecondsSinceEpoch);
      } else {
        return false;
      }
      return !scheduled.isAfter(now);
    } catch (DateTimeException error) {
      Log.e(TAG, "Invalid scheduled prayer alert: " + notification.id, error);
      throw error;
    }
  }
}
