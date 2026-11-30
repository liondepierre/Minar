import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../l10n/app_strings.dart';
import '../models/prayer_schedule.dart';
import '../models/weekly_schedule.dart';
import 'pinned_notification_service.dart';

Map<String, Object> pinnedNotificationPayload(
  PrayerSchedule schedule,
  NextPrayer nextPrayer, {
  required bool useTurkish,
  required AppStrings strings,
  required String style,
  String theme = 'pixel',
  String accent = 'gold',
  String labelFormat = 'dual',
  List<PrayerSchedule>? days,
  bool alertsEnabled = true,
}) =>
    {
      'label':
          '${strings.nextPrayerTitle} · ${nextPrayer.item.type.displayName(useTurkish: useTurkish)}',
      'time': nextPrayer.item.time,
      'remaining':
          '${nextPrayer.formatRemaining(strings)} ${strings.remaining}',
      'style': style,
      'names': schedule.items
          .map((item) => item.type.displayName(useTurkish: useTurkish))
          .toList(),
      'times': schedule.items.map((item) => item.time).toList(),
      'nextIndex': schedule.items
          .indexWhere((item) => item.type == nextPrayer.item.type),
      'location': [schedule.city, schedule.country]
          .where((part) => part.trim().isNotEmpty)
          .join(', '),
      'hijriDate': schedule.hijriDate,
      'nextPrayerEpochMs': nextPrayer.item.dateTime.millisecondsSinceEpoch,
      'theme': theme,
      'accent': accent,
      'labelFormat': labelFormat,
      'nextPrayerLabel': strings.nextPrayerTitle,
      'refreshLabel': strings.widgetRefresh,
      'muteLabel': strings.muteNextPrayer,
      'openLabel': strings.openApp,
      'unpinLabel': strings.unpin,
      'alertsEnabled': alertsEnabled,
      'days': [
        for (final (dayIndex, day)
            in (days?.isNotEmpty == true ? days! : [schedule]).indexed)
          {
            'date': DateTime(day.effectiveDate.year, day.effectiveDate.month,
                    day.effectiveDate.day)
                .millisecondsSinceEpoch,
            'hijriDate': day.hijriDate,
            'prayers': [
              for (final (index, item) in day.items.indexed)
                {
                  'tr': item.type.turkishName,
                  'en': item.type.englishName,
                  'ar': item.type.arabicName,
                  'time': item.time,
                  'timestamp': item.dateTime.millisecondsSinceEpoch,
                  'alertId': dayIndex * 10 + index,
                },
            ],
          },
      ],
    };

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const MethodChannel _nativeChannel =
      MethodChannel('com.minar.app/pinned_notification');

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final PinnedNotificationService pinned = PinnedNotificationService();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _plugin.initialize(initSettings);
      tz.initializeTimeZones();
      if (Platform.isAndroid) {
        try {
          final tzName =
              await _nativeChannel.invokeMethod<String>('getLocalTimeZone');
          if (tzName != null && tzName.isNotEmpty) {
            tz.setLocalLocation(tz.getLocation(tzName));
          }
        } catch (error, stack) {
          debugPrint('Failed to load local time zone: $error\n$stack');
        }
      }
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.deleteNotificationChannel('minar_pinned_channel');

      // Register high-priority prayer notification channel for reliable alerts
      const prayerChannel = AndroidNotificationChannel(
        'minar_prayer_channel',
        'Minar Prayer Notifications',
        description: 'Notifications for daily salah prayer times',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidPlugin?.createNotificationChannel(prayerChannel);

      _isInitialized = true;
    } catch (e) {
      // Graceful fallback: notifications disabled on unsupported/misconfigured test hosts
      _isInitialized = false;
    }
  }

  Future<void> requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (error, stack) {
      debugPrint('Failed to cancel notifications: $error\n$stack');
    }
  }

  static const int _pinnedNotificationId = 888;

  Future<void> updatePinnedNotification(
    PrayerSchedule schedule,
    NextPrayer? nextPrayer, {
    required bool useTurkish,
    required AppStrings strings,
    String style = 'next',
    String theme = 'pixel',
    String accent = 'gold',
    String labelFormat = 'dual',
    List<PrayerSchedule>? days,
    bool alertsEnabled = true,
    bool enable = false,
  }) async {
    if (nextPrayer == null) return;
    final label =
        '${strings.nextPrayerTitle} · ${nextPrayer.item.type.displayName(useTurkish: useTurkish)}';
    final time = nextPrayer.item.time;
    final remaining =
        '${nextPrayer.formatRemaining(strings)} ${strings.remaining}';
    try {
      if (Platform.isAndroid) {
        final payload = pinnedNotificationPayload(schedule, nextPrayer,
            useTurkish: useTurkish,
            strings: strings,
            style: style,
            theme: theme,
            accent: accent,
            labelFormat: labelFormat,
            days: days,
            alertsEnabled: alertsEnabled);
        if (enable) {
          await pinned.enablePayload(payload);
        } else {
          await pinned.updatePayload(payload);
        }
        return;
      }

      if (!_isInitialized) await init();
      if (!_isInitialized) return;
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
      );
      await _plugin.show(
        _pinnedNotificationId,
        label,
        '$time · $remaining',
        const NotificationDetails(iOS: darwinDetails),
      );
    } catch (error, stack) {
      debugPrint('Failed to update pinned notification: $error\n$stack');
      rethrow;
    }
  }

  Future<void> cancelPinnedNotification() async {
    if (Platform.isAndroid) {
      try {
        await pinned.disable();
      } catch (error, stack) {
        debugPrint('Failed to disable pinned notification: $error\n$stack');
        rethrow;
      }
    }
    try {
      await _plugin.cancel(_pinnedNotificationId);
    } catch (error, stack) {
      debugPrint('Failed to cancel pinned notification: $error\n$stack');
    }
  }

  Future<void> sendTestNotification({required bool useTurkish}) async {
    try {
      if (!_isInitialized) await init();
      if (!_isInitialized) return;

      const androidDetails = AndroidNotificationDetails(
        'minar_prayer_channel',
        'Minar Prayer Notifications',
        channelDescription: 'Notifications for daily salah prayer times',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );

      final title =
          useTurkish ? 'Minar Test Bildirimi' : 'Minar Test Notification';
      final body = useTurkish
          ? 'Ezan ve namaz vakti bildirimleri düzgün çalışıyor.'
          : 'Salah prayer notifications are working properly.';

      await _plugin.show(
        999,
        title,
        body,
        const NotificationDetails(android: androidDetails, iOS: darwinDetails),
      );
    } catch (_) {}
  }

  Future<void> scheduleWeeklyPrayerReminders(
    WeeklySchedule weekly, {
    required bool useTurkish,
  }) async {
    try {
      if (!_isInitialized) await init();
      if (!_isInitialized) return;

      // Cancel previous prayer reminder notifications (IDs 0..70)
      for (int i = 0; i <= 70; i++) {
        await _plugin.cancel(i);
      }

      final now = DateTime.now();
      final mutedEpoch = Platform.isAndroid
          ? await _nativeChannel.invokeMethod<int>('mutedPrayerEpoch')
          : null;

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final bool canExact =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
      final scheduleMode = canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      const androidDetails = AndroidNotificationDetails(
        'minar_prayer_channel',
        'Minar Prayer Notifications',
        channelDescription: 'Notifications for daily salah prayer times',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      // Iterate through the week's days and schedule all upcoming prayers
      for (int dayIdx = 0; dayIdx < weekly.days.length; dayIdx++) {
        final daySchedule = weekly.days[dayIdx];
        for (int pIdx = 0; pIdx < daySchedule.items.length; pIdx++) {
          final item = daySchedule.items[pIdx];
          if (item.dateTime.isAfter(now) &&
              item.dateTime.millisecondsSinceEpoch != mutedEpoch) {
            final prayerName = item.type.displayName(useTurkish: useTurkish);
            final title = '$prayerName (${item.time})';
            final body = useTurkish
                ? '$prayerName vakti girdi.'
                : 'Time for $prayerName prayer.';

            final scheduledTz = tz.TZDateTime(
              tz.local,
              item.dateTime.year,
              item.dateTime.month,
              item.dateTime.day,
              item.dateTime.hour,
              item.dateTime.minute,
            );

            final notifId = dayIdx * 10 + pIdx;

            await _plugin.zonedSchedule(
              notifId,
              title,
              body,
              scheduledTz,
              notificationDetails,
              androidScheduleMode: scheduleMode,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          }
        }
      }
    } catch (_) {}
  }

  Future<void> schedulePrayerReminders(
    PrayerSchedule schedule, {
    required bool useTurkish,
  }) async {
    try {
      if (!_isInitialized) await init();
      if (!_isInitialized) return;

      // Cancel previous scheduled reminders (IDs 0..5)
      for (int i = 0; i < 6; i++) {
        await _plugin.cancel(i);
      }

      final now = DateTime.now();
      final mutedEpoch = Platform.isAndroid
          ? await _nativeChannel.invokeMethod<int>('mutedPrayerEpoch')
          : null;

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final bool canExact =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
      final scheduleMode = canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      const androidDetails = AndroidNotificationDetails(
        'minar_prayer_channel',
        'Minar Prayer Notifications',
        channelDescription: 'Notifications for daily salah prayer times',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      for (int i = 0; i < schedule.items.length; i++) {
        final item = schedule.items[i];
        if (item.dateTime.isAfter(now) &&
            item.dateTime.millisecondsSinceEpoch != mutedEpoch) {
          final prayerName = item.type.displayName(useTurkish: useTurkish);
          final title = '$prayerName (${item.time})';
          final body = useTurkish
              ? '$prayerName vakti girdi.'
              : 'Time for $prayerName prayer.';

          final scheduledTz = tz.TZDateTime(
            tz.local,
            item.dateTime.year,
            item.dateTime.month,
            item.dateTime.day,
            item.dateTime.hour,
            item.dateTime.minute,
          );

          await _plugin.zonedSchedule(
            i,
            title,
            body,
            scheduledTz,
            notificationDetails,
            androidScheduleMode: scheduleMode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }
    } catch (e) {
      // Non-fatal
    }
  }

  String timeFormat(String time) => time;
}
