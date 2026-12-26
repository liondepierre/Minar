import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../l10n/app_strings.dart';
import '../models/prayer_schedule.dart';
import '../models/prayer_type.dart';
import '../models/weekly_schedule.dart';
import 'pinned_notification_service.dart';

class ScheduledPrayerAlert {
  final int id;
  final PrayerType type;
  final DateTime scheduledAt;
  final String title;
  final String body;
  final bool isPreReminder;
  final int prayerEpochMs;

  const ScheduledPrayerAlert({
    required this.id,
    required this.type,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.isPreReminder,
    required this.prayerEpochMs,
  });
}

class PrayerReminderUpdateQueue {
  Future<void> _pending = Future.value();
  int _revision = 0;

  Future<void> run(Future<void> Function() update) {
    final revision = ++_revision;
    final result = _pending.then((_) async {
      if (revision == _revision) await update();
    });
    _pending =
        result.then<void>((_) {}, onError: (Object error, StackTrace stack) {
      debugPrint('Failed to update prayer reminders: $error\n$stack');
    });
    return result;
  }
}

/// Builds deterministic scheduled alerts (main + optional pre-prayer reminders)
/// for up to 8 days so AlarmManager is never flooded.
List<ScheduledPrayerAlert> buildScheduledPrayerAlerts(
  List<PrayerSchedule> days, {
  required DateTime now,
  required bool useTurkish,
  AppStrings? strings,
  Map<PrayerType, bool>? enabledPrayers,
  int prePrayerMinutes = 0,
  int? mutedEpochMs,
  int maxDays = 8,
}) {
  final resolvedStrings =
      strings ?? (useTurkish ? AppStrings.tr : AppStrings.en);
  final language = resolvedStrings.code;
  final alerts = <ScheduledPrayerAlert>[];
  final limit = days.length < maxDays ? days.length : maxDays;

  for (int dayIdx = 0; dayIdx < limit; dayIdx++) {
    final daySchedule = days[dayIdx];
    for (int pIdx = 0; pIdx < daySchedule.items.length; pIdx++) {
      final item = daySchedule.items[pIdx];
      final isEnabled =
          enabledPrayers?[item.type] ?? (item.type != PrayerType.sunrise);
      if (!isEnabled) continue;

      final prayerEpoch = item.dateTime.millisecondsSinceEpoch;
      if (mutedEpochMs != null && prayerEpoch == mutedEpochMs) continue;

      final prayerName =
          item.type.displayName(useTurkish: useTurkish, language: language);

      if (prePrayerMinutes > 0) {
        final preTime =
            item.dateTime.subtract(Duration(minutes: prePrayerMinutes));
        if (preTime.isAfter(now)) {
          alerts.add(ScheduledPrayerAlert(
            id: 200 + dayIdx * 10 + pIdx,
            type: item.type,
            scheduledAt: preTime,
            title: resolvedStrings.prePrayerReminderTitle(
              prayerName,
              prePrayerMinutes,
            ),
            body: resolvedStrings.prePrayerReminderBody(prayerName, item.time),
            isPreReminder: true,
            prayerEpochMs: prayerEpoch,
          ));
        }
      }

      if (item.dateTime.isAfter(now)) {
        alerts.add(ScheduledPrayerAlert(
          id: dayIdx * 10 + pIdx,
          type: item.type,
          scheduledAt: item.dateTime,
          title: '$prayerName (${item.time})',
          body: resolvedStrings.prayerTimeEntered(prayerName),
          isPreReminder: false,
          prayerEpochMs: prayerEpoch,
        ));
      }
    }
  }
  return alerts;
}

bool _isPrayerAlertId(int id) =>
    (id >= 0 && id <= 79) || (id >= 200 && id <= 279);

tz.TZDateTime _alertTime(ScheduledPrayerAlert alert) => tz.TZDateTime(
      tz.local,
      alert.scheduledAt.year,
      alert.scheduledAt.month,
      alert.scheduledAt.day,
      alert.scheduledAt.hour,
      alert.scheduledAt.minute,
    );

String prayerAlertPayload(ScheduledPrayerAlert alert, bool canExact) =>
    'minar-prayer-v1:${_alertTime(alert).millisecondsSinceEpoch}:$canExact';

({Set<int> cancelIds, List<ScheduledPrayerAlert> schedule})
    planPrayerAlertUpdates(
  List<ScheduledPrayerAlert> alerts,
  List<PendingNotificationRequest> pending,
  Set<int> activeIds, {
  required bool canExact,
}) {
  final desired = {for (final alert in alerts) alert.id: alert};
  final current = {
    for (final request in pending)
      if (_isPrayerAlertId(request.id)) request.id: request,
  };
  final cancelIds = activeIds.where(_isPrayerAlertId).toSet();
  final schedule = <ScheduledPrayerAlert>[];
  for (final request in current.values) {
    final alert = desired[request.id];
    if (alert == null ||
        request.title != alert.title ||
        request.body != alert.body ||
        request.payload != prayerAlertPayload(alert, canExact)) {
      cancelIds.add(request.id);
    }
  }
  for (final alert in alerts) {
    if (!current.containsKey(alert.id) || cancelIds.contains(alert.id)) {
      schedule.add(alert);
    }
  }
  return (cancelIds: cancelIds, schedule: schedule);
}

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
      'useTurkish': useTurkish,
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
  final PrayerReminderUpdateQueue _prayerUpdates = PrayerReminderUpdateQueue();
  bool _isInitialized = false;

  Future<void> _refreshLocalTimeZone() async {
    if (!Platform.isAndroid) return;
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
      await _refreshLocalTimeZone();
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
    final canExact = await androidPlugin?.canScheduleExactNotifications();
    if (canExact == false) {
      await androidPlugin?.requestExactAlarmsPermission();
    }
  }

  Future<void> cancelScheduledPrayerReminders() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      final idsToCancel = <int>{
        for (final request in pending)
          if (_isPrayerAlertId(request.id)) request.id,
      };
      if (Platform.isAndroid) {
        final active = await _plugin.getActiveNotifications();
        for (final notification in active) {
          final id = notification.id;
          if (id != null && notification.tag == null && _isPrayerAlertId(id)) {
            idsToCancel.add(id);
          }
        }
      }
      for (final id in idsToCancel) {
        await _plugin.cancel(id);
      }
    } catch (error, stack) {
      debugPrint('Failed to cancel prayer reminders: $error\n$stack');
    }
  }

  Future<void> cancelAll() async {
    await _prayerUpdates.run(cancelScheduledPrayerReminders);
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
    AppStrings? strings,
    Map<PrayerType, bool>? enabledPrayers,
    int prePrayerMinutes = 0,
  }) async {
    await _prayerUpdates.run(() => _scheduleAlertsForDays(
          weekly.days,
          useTurkish: useTurkish,
          strings: strings,
          enabledPrayers: enabledPrayers,
          prePrayerMinutes: prePrayerMinutes,
        ));
  }

  Future<void> schedulePrayerReminders(
    PrayerSchedule schedule, {
    required bool useTurkish,
    AppStrings? strings,
    Map<PrayerType, bool>? enabledPrayers,
    int prePrayerMinutes = 0,
  }) async {
    await _prayerUpdates.run(() => _scheduleAlertsForDays(
          [schedule],
          useTurkish: useTurkish,
          strings: strings,
          enabledPrayers: enabledPrayers,
          prePrayerMinutes: prePrayerMinutes,
        ));
  }

  Future<void> _scheduleAlertsForDays(
    List<PrayerSchedule> days, {
    required bool useTurkish,
    AppStrings? strings,
    Map<PrayerType, bool>? enabledPrayers,
    int prePrayerMinutes = 0,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      if (!_isInitialized) await init();
      if (!_isInitialized) return;
      await _refreshLocalTimeZone();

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

      final alerts = buildScheduledPrayerAlerts(
        days,
        now: now,
        useTurkish: useTurkish,
        strings: strings,
        enabledPrayers: enabledPrayers,
        prePrayerMinutes: prePrayerMinutes,
        mutedEpochMs: mutedEpoch,
      );

      var toSchedule = alerts;
      var cancelled = 0;
      if (Platform.isAndroid) {
        final pending = await _plugin.pendingNotificationRequests();
        final active = await _plugin.getActiveNotifications();
        final changes = planPrayerAlertUpdates(
          alerts,
          pending,
          {
            for (final notification in active)
              if (notification.id != null && notification.tag == null)
                notification.id!,
          },
          canExact: canExact,
        );
        for (final id in changes.cancelIds) {
          await _plugin.cancel(id);
        }
        cancelled = changes.cancelIds.length;
        toSchedule = changes.schedule;
      } else {
        await cancelScheduledPrayerReminders();
      }

      for (final alert in toSchedule) {
        final scheduledTz = _alertTime(alert);
        if (!scheduledTz.isAfter(tz.TZDateTime.now(tz.local))) continue;
        await _plugin.zonedSchedule(
          alert.id,
          alert.title,
          alert.body,
          scheduledTz,
          notificationDetails,
          androidScheduleMode: scheduleMode,
          payload: prayerAlertPayload(alert, canExact),
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
      debugPrint(
        'Prayer reminder update: $cancelled cancelled, '
        '${toSchedule.length} scheduled in ${stopwatch.elapsedMilliseconds}ms',
      );
    } catch (error, stack) {
      debugPrint('Failed to schedule prayer reminders: $error\n$stack');
    }
  }

  String timeFormat(String time) => time;
}
