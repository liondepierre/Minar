package com.dexterous.flutterlocalnotifications;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;
import android.util.Log;
import com.dexterous.flutterlocalnotifications.models.NotificationDetails;
import com.dexterous.flutterlocalnotifications.models.NotificationStyle;
import com.dexterous.flutterlocalnotifications.models.ScheduleMode;
import com.dexterous.flutterlocalnotifications.models.styles.DefaultStyleInformation;
import com.google.gson.Gson;
import com.google.gson.reflect.TypeToken;
import java.lang.reflect.Type;
import java.time.DateTimeException;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

public final class MinarScheduledNotificationAccess {
  private static final String TAG = "MinarScheduledAccess";
  public static final String CACHE_NAME = "scheduled_notifications";
  public static final String PRAYER_CHANNEL_ID = "minar_prayer_channel";
  public static final String PRAYER_CHANNEL_NAME = "Minar Prayer Notifications";
  public static final String PRAYER_CHANNEL_DESCRIPTION =
      "Notifications for daily salah prayer times";
  private static final int PRE_REMINDER_OFFSET = 200;
  private static final int IMPORTANCE_MAX = 5;
  private static final int PRIORITY_MAX = 2;

  private MinarScheduledNotificationAccess() {}

  public static Gson buildGson() {
    return FlutterLocalNotificationsPlugin.buildGson();
  }

  public static boolean isPrayerAlertId(Integer id) {
    return id != null && ((id >= 0 && id <= 79) || (id >= 200 && id <= 279));
  }

  public static boolean isNonRepeatingPrayerAlert(NotificationDetails notification) {
    return notification != null
        && isPrayerAlertId(notification.id)
        && notification.repeatInterval == null
        && notification.repeatIntervalMilliseconds == null
        && notification.scheduledNotificationRepeatFrequency == null
        && notification.matchDateTimeComponents == null;
  }

  public static Instant scheduledInstant(NotificationDetails notification) {
    if (notification == null) return null;
    if (notification.scheduledDateTime != null && notification.timeZoneName != null) {
      return LocalDateTime.parse(notification.scheduledDateTime)
          .atZone(ZoneId.of(notification.timeZoneName))
          .toInstant();
    }
    if (notification.millisecondsSinceEpoch != null) {
      return Instant.ofEpochMilli(notification.millisecondsSinceEpoch);
    }
    return null;
  }

  public static NotificationDetails buildPrayerAlertDetails(
      int id,
      String title,
      String body,
      String localDateTimeIso,
      String timeZoneName,
      boolean canExact,
      String payload) {
    NotificationDetails details = new NotificationDetails();
    details.id = id;
    details.title = title;
    details.body = body;
    details.channelId = PRAYER_CHANNEL_ID;
    details.channelName = PRAYER_CHANNEL_NAME;
    details.channelDescription = PRAYER_CHANNEL_DESCRIPTION;
    details.channelShowBadge = true;
    details.importance = IMPORTANCE_MAX;
    details.priority = PRIORITY_MAX;
    details.playSound = true;
    details.enableVibration = true;
    details.autoCancel = true;
    details.style = NotificationStyle.Default;
    details.styleInformation = new DefaultStyleInformation(false, false);
    details.scheduleMode =
        canExact ? ScheduleMode.exactAllowWhileIdle : ScheduleMode.inexactAllowWhileIdle;
    details.scheduledDateTime = localDateTimeIso;
    details.timeZoneName = timeZoneName;
    details.payload = payload;
    return details;
  }

  public static List<Integer> findMatchingPrayerAlertIds(
      List<NotificationDetails> cached, long prayerEpochMs) {
    Set<Integer> matched = new LinkedHashSet<>();
    if (cached == null) return new ArrayList<>();
    long targetMinute = Math.floorDiv(prayerEpochMs, 60_000L);
    for (NotificationDetails notification : cached) {
      if (notification == null || notification.id == null) continue;
      if (notification.id < 0 || notification.id > 79) continue;
      try {
        Instant instant = scheduledInstant(notification);
        if (instant == null) continue;
        if (Math.floorDiv(instant.toEpochMilli(), 60_000L) == targetMinute) {
          matched.add(notification.id);
          matched.add(PRE_REMINDER_OFFSET + notification.id);
        }
      } catch (DateTimeException error) {
        Log.w(TAG, "Skipping corrupt cached notification id=" + notification.id, error);
      }
    }
    return new ArrayList<>(matched);
  }

  public static void cancel(Context context, int id) {
    cancelPendingAlarm(context, id);
    FlutterLocalNotificationsPlugin.removeNotificationFromCache(context, id);
  }

  public static void cancelMatchingPrayerAlerts(
      Context context, long prayerEpochMs, int fallbackAlertId) {
    SharedPreferences prefs = context.getSharedPreferences(CACHE_NAME, Context.MODE_PRIVATE);
    Gson gson = buildGson();
    ArrayList<NotificationDetails> cached = loadCache(prefs, gson);
    List<Integer> matchedIds = findMatchingPrayerAlertIds(cached, prayerEpochMs);
    if (matchedIds.isEmpty() && fallbackAlertId >= 0 && fallbackAlertId <= 79) {
      matchedIds.add(fallbackAlertId);
      matchedIds.add(PRE_REMINDER_OFFSET + fallbackAlertId);
    }
    if (matchedIds.isEmpty()) return;

    Set<Integer> idSet = new LinkedHashSet<>(matchedIds);
    for (int id : idSet) {
      cancelPendingAlarm(context, id);
    }
    if (!cached.isEmpty()) {
      boolean changed = cached.removeIf(n -> n != null && n.id != null && idSet.contains(n.id));
      if (changed) {
        prefs.edit().putString(CACHE_NAME, gson.toJson(cached)).commit();
      }
    }
  }

  public static boolean canScheduleExact(Context context) {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true;
    AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
    return alarmManager != null && alarmManager.canScheduleExactAlarms();
  }

  public static void replaceAllPrayerAlerts(
      Context context, List<NotificationDetails> newAlerts) {
    SharedPreferences prefs = context.getSharedPreferences(CACHE_NAME, Context.MODE_PRIVATE);
    Gson gson = buildGson();
    ArrayList<NotificationDetails> cached = loadCache(prefs, gson);
    ArrayList<NotificationDetails> retained = new ArrayList<>();
    for (NotificationDetails existing : cached) {
      if (isNonRepeatingPrayerAlert(existing)) {
        cancelPendingAlarm(context, existing.id);
      } else if (existing != null) {
        retained.add(existing);
      }
    }
    if (newAlerts != null) {
      for (NotificationDetails alert : newAlerts) {
        if (alert != null && alert.id != null) {
          cancelPendingAlarm(context, alert.id);
          retained.add(alert);
        }
      }
    }
    if (!prefs.edit().putString(CACHE_NAME, gson.toJson(retained)).commit()) {
      Log.e(TAG, "Failed to persist scheduled prayer alerts");
      return;
    }
    if (newAlerts == null) return;
    AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
    if (alarmManager == null) return;
    boolean canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S
        || alarmManager.canScheduleExactAlarms();
    for (NotificationDetails alert : newAlerts) {
      scheduleSingleAlert(context, alarmManager, gson, alert, canExact);
    }
  }

  public static void rescheduleCachedSafely(Context context) {
    SharedPreferences prefs = context.getSharedPreferences(CACHE_NAME, Context.MODE_PRIVATE);
    Gson gson = buildGson();
    ArrayList<NotificationDetails> notifications = loadCache(prefs, gson);
    if (notifications.isEmpty()) return;

    ArrayList<Integer> removedIds =
        MinarNotificationBootReceiver.pruneInvalidOrExpiredPrayerAlerts(
            notifications, Instant.now());
    if (!removedIds.isEmpty()) {
      prefs.edit().putString(CACHE_NAME, gson.toJson(notifications)).commit();
      for (int id : removedIds) {
        cancelPendingAlarm(context, id);
      }
    }

    AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
    if (alarmManager == null) return;
    boolean canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S
        || alarmManager.canScheduleExactAlarms();

    boolean updated = false;
    for (NotificationDetails details : notifications) {
      if (details == null || details.id == null) continue;
      try {
        if (!canExact && details.scheduleMode != null && details.scheduleMode.useExactAlarm()) {
          details.scheduleMode = ScheduleMode.inexactAllowWhileIdle;
          updated = true;
        }
        if (details.repeatInterval != null || details.repeatIntervalMilliseconds != null) {
          continue;
        }
        scheduleSingleAlert(context, alarmManager, gson, details, canExact);
      } catch (RuntimeException error) {
        Log.e(TAG, "Failed to reschedule notification id=" + details.id, error);
      }
    }
    if (updated) {
      prefs.edit().putString(CACHE_NAME, gson.toJson(notifications)).commit();
    }
  }

  private static void scheduleSingleAlert(
      Context context,
      AlarmManager alarmManager,
      Gson gson,
      NotificationDetails details,
      boolean canExact) {
    Instant instant;
    try {
      instant = scheduledInstant(details);
    } catch (DateTimeException error) {
      Log.e(TAG, "Invalid schedule for alert id=" + details.id, error);
      return;
    }
    if (instant == null || !instant.isAfter(Instant.now())) return;
    long triggerAtMs = instant.toEpochMilli();

    if (!canExact && details.scheduleMode != null && details.scheduleMode.useExactAlarm()) {
      details.scheduleMode = ScheduleMode.inexactAllowWhileIdle;
    }
    Intent intent = new Intent(context, ScheduledNotificationReceiver.class);
    intent.putExtra(FlutterLocalNotificationsPlugin.NOTIFICATION_DETAILS, gson.toJson(details));
    int flags = PendingIntent.FLAG_UPDATE_CURRENT;
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      flags |= PendingIntent.FLAG_IMMUTABLE;
    }
    PendingIntent pending =
        PendingIntent.getBroadcast(context, details.id, intent, flags);
    boolean useExact = canExact
        && details.scheduleMode != null
        && details.scheduleMode.useExactAlarm();
    try {
      if (useExact) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
          alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pending);
        } else {
          alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pending);
        }
      } else {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
          alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pending);
        } else {
          alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pending);
        }
      }
    } catch (SecurityException error) {
      Log.w(TAG, "Exact alarm denied for id=" + details.id + ", falling back to inexact", error);
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pending);
      } else {
        alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pending);
      }
    }
  }

  static ArrayList<NotificationDetails> loadCache(SharedPreferences prefs, Gson gson) {
    String json = prefs.getString(CACHE_NAME, null);
    if (json == null || json.isEmpty()) return new ArrayList<>();
    try {
      Type type = new TypeToken<ArrayList<NotificationDetails>>() {}.getType();
      ArrayList<NotificationDetails> list = gson.fromJson(json, type);
      return list != null ? list : new ArrayList<>();
    } catch (RuntimeException error) {
      Log.e(TAG, "Corrupt scheduled notification cache", error);
      return new ArrayList<>();
    }
  }

  static void cancelPendingAlarm(Context context, int id) {
    Intent intent = new Intent(context, ScheduledNotificationReceiver.class);
    int flags = PendingIntent.FLAG_NO_CREATE;
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) flags |= PendingIntent.FLAG_IMMUTABLE;
    PendingIntent pending = PendingIntent.getBroadcast(context, id, intent, flags);
    if (pending != null) {
      AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
      if (alarmManager != null) {
        alarmManager.cancel(pending);
      }
      pending.cancel();
    }
  }
}
