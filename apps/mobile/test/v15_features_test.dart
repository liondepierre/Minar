import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:minar_mobile/l10n/app_strings.dart';
import 'package:minar_mobile/main.dart';
import 'package:minar_mobile/models/calculation_method.dart';
import 'package:minar_mobile/models/prayer_schedule.dart';
import 'package:minar_mobile/models/prayer_type.dart';
import 'package:minar_mobile/models/weekly_schedule.dart';
import 'package:minar_mobile/services/aladhan_service.dart';
import 'package:minar_mobile/services/notification_service.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/services/system_health_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/screens/first_launch_setup_screen.dart';
import 'package:minar_mobile/ui/screens/home_screen.dart';
import 'package:minar_mobile/ui/widgets/prayer_tile.dart';
import 'package:minar_mobile/ui/widgets/settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;

class _DelayedNotifications extends Fake implements NotificationService {
  final pending = Completer<void>();

  @override
  Future<void> schedulePrayerReminders(
    PrayerSchedule schedule, {
    required bool useTurkish,
    AppStrings? strings,
    Map<PrayerType, bool>? enabledPrayers,
    int prePrayerMinutes = 0,
  }) =>
      pending.future;

  @override
  Future<void> scheduleWeeklyPrayerReminders(
    WeeklySchedule weekly, {
    required bool useTurkish,
    AppStrings? strings,
    Map<PrayerType, bool>? enabledPrayers,
    int prePrayerMinutes = 0,
  }) =>
      pending.future;
}

class _DelayedPermissions extends Fake implements NotificationService {
  final pending = Completer<void>();
  int scheduled = 0;
  int cancelled = 0;

  @override
  Future<void> requestPermissions() => pending.future;

  @override
  Future<void> cancelAll() async => cancelled++;

  @override
  Future<void> schedulePrayerReminders(
    PrayerSchedule schedule, {
    required bool useTurkish,
    AppStrings? strings,
    Map<PrayerType, bool>? enabledPrayers,
    int prePrayerMinutes = 0,
  }) async =>
      scheduled++;
}

PrayerSchedule _daySchedule(DateTime day) {
  return PrayerSchedule(
    city: 'SecretCity',
    country: 'SecretCountry',
    method: CalculationMethod.diyanet,
    hijriDate: '1 Recep 1448 AH',
    gregorianDate: '${day.day}.${day.month}.${day.year}',
    date: DateTime(day.year, day.month, day.day),
    items: [
      PrayerItem(
        type: PrayerType.fajr,
        time: '05:30',
        dateTime: DateTime(day.year, day.month, day.day, 5, 30),
      ),
      PrayerItem(
        type: PrayerType.sunrise,
        time: '07:10',
        dateTime: DateTime(day.year, day.month, day.day, 7, 10),
      ),
      PrayerItem(
        type: PrayerType.dhuhr,
        time: '12:30',
        dateTime: DateTime(day.year, day.month, day.day, 12, 30),
      ),
      PrayerItem(
        type: PrayerType.asr,
        time: '15:15',
        dateTime: DateTime(day.year, day.month, day.day, 15, 15),
      ),
      PrayerItem(
        type: PrayerType.maghrib,
        time: '17:45',
        dateTime: DateTime(day.year, day.month, day.day, 17, 45),
      ),
      PrayerItem(
        type: PrayerType.isha,
        time: '19:20',
        dateTime: DateTime(day.year, day.month, day.day, 19, 20),
      ),
    ],
  );
}

void main() {
  group('Per-prayer alerts & pre-prayer reminders', () {
    test('only changed prayer alerts are cancelled or scheduled', () {
      tz.initializeTimeZones();
      final day = _daySchedule(DateTime(2026, 12, 23));
      final main = buildScheduledPrayerAlerts(
        [day],
        now: DateTime(2026, 12, 23),
        useTurkish: false,
      );
      final withPre = buildScheduledPrayerAlerts(
        [day],
        now: DateTime(2026, 12, 23),
        useTurkish: false,
        prePrayerMinutes: 5,
      );
      final pending = [
        for (final alert in main)
          PendingNotificationRequest(
            alert.id,
            alert.title,
            alert.body,
            prayerAlertPayload(alert, true),
          ),
        const PendingNotificationRequest(999, 'test', 'test', null),
      ];

      final added =
          planPrayerAlertUpdates(withPre, pending, {}, canExact: true);
      expect(added.cancelIds, isEmpty);
      expect(added.schedule.map((a) => a.id).toSet(),
          withPre.where((a) => a.isPreReminder).map((a) => a.id).toSet());

      final allPending = [
        ...pending,
        for (final alert in withPre.where((a) => a.isPreReminder))
          PendingNotificationRequest(
            alert.id,
            alert.title,
            alert.body,
            prayerAlertPayload(alert, true),
          ),
      ];
      final removed = planPrayerAlertUpdates(
        main,
        allPending,
        {main.first.id, 888},
        canExact: true,
      );
      expect(removed.cancelIds, {
        main.first.id,
        ...withPre.where((a) => a.isPreReminder).map((a) => a.id),
      });
      expect(removed.schedule.map((a) => a.id), [main.first.id]);

      final changedMode =
          planPrayerAlertUpdates(main, pending, {}, canExact: false);
      expect(changedMode.cancelIds, main.map((a) => a.id).toSet());
      expect(changedMode.schedule.length, main.length);
      final legacy = [
        PendingNotificationRequest(
            main.first.id, main.first.title, main.first.body, null),
      ];
      final migration =
          planPrayerAlertUpdates([main.first], legacy, {}, canExact: true);
      expect(migration.cancelIds, {main.first.id});
      expect(migration.schedule.single.id, main.first.id);
      final changedTitle = [
        PendingNotificationRequest(
          main.first.id,
          'Old title',
          main.first.body,
          prayerAlertPayload(main.first, true),
        ),
      ];
      final renamed = planPrayerAlertUpdates([main.first], changedTitle, {},
          canExact: true);
      expect(renamed.cancelIds, {main.first.id});
      expect(renamed.schedule.single.id, main.first.id);
    });

    test('rapid reminder changes run serially and keep the latest selection',
        () async {
      final queue = PrayerReminderUpdateQueue();
      final started = Completer<void>();
      final finish = Completer<void>();
      final calls = <String>[];
      final first = queue.run(() async {
        calls.add('first');
        started.complete();
        await finish.future;
      });
      await started.future;
      final skipped = queue.run(() async => calls.add('outdated'));
      final latest = queue.run(() async => calls.add('latest'));
      finish.complete();
      await Future.wait([first, skipped, latest]);
      expect(calls, ['first', 'latest']);
    });

    testWidgets('turning alerts off while permission is pending keeps them off',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      storage.notificationsEnabled = false;
      final notifications = _DelayedPermissions();
      final controller = PrayerController(storage, notifications: notifications);
      addTearDown(controller.dispose);

      final enabling = controller.toggleNotifications();
      await controller.toggleNotifications();
      notifications.pending.complete();
      await enabling;

      expect(notifications.cancelled, 1);
      expect(notifications.scheduled, 0);
      expect(controller.notificationsEnabled, isFalse);
    });

    testWidgets('alert settings notify immediately while scheduling is pending',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final notifications = _DelayedNotifications();
      final controller = PrayerController(
        await StorageService.init(),
        notifications: notifications,
      );
      addTearDown(controller.dispose);
      var updates = 0;
      controller.addListener(() => updates++);

      final first = controller.setPrayerAlertEnabled(PrayerType.fajr, false);
      expect(controller.isPrayerAlertEnabled(PrayerType.fajr), isFalse);
      expect(updates, 1);
      final second = controller.setPrePrayerMinutes(15);
      expect(controller.prePrayerMinutes, 15);
      expect(updates, 2);

      notifications.pending.complete();
      await Future.wait([first, second]);
    });

    test('defaults have 5 fard prayers ON, Sunrise OFF, and pre-prayer OFF',
        () async {
      SharedPreferences.setMockInitialValues({'minar_auto_location': false});
      final storage = await StorageService.init();

      expect(storage.isPrayerAlertEnabled(PrayerType.fajr), isTrue);
      expect(storage.isPrayerAlertEnabled(PrayerType.sunrise), isFalse);
      expect(storage.isPrayerAlertEnabled(PrayerType.dhuhr), isTrue);
      expect(storage.isPrayerAlertEnabled(PrayerType.asr), isTrue);
      expect(storage.isPrayerAlertEnabled(PrayerType.maghrib), isTrue);
      expect(storage.isPrayerAlertEnabled(PrayerType.isha), isTrue);
      expect(storage.prePrayerMinutes, 0);

      storage.prePrayerMinutes = 15;
      expect(storage.prePrayerMinutes, 15);
      storage.prePrayerMinutes = 999; // invalid falls back to 0
      expect(storage.prePrayerMinutes, 0);
    });

    test(
        'buildScheduledPrayerAlerts filters disabled/past/muted prayers and separates pre-reminder IDs',
        () {
      final day0 = DateTime(2026, 12, 22);
      final days = List.generate(
        10,
        (i) => _daySchedule(day0.add(Duration(days: i))),
      );
      final now = DateTime(2026, 12, 22, 12, 20);
      final mutedAsr = DateTime(2026, 12, 22, 15, 15).millisecondsSinceEpoch;

      final alerts = buildScheduledPrayerAlerts(
        days,
        now: now,
        useTurkish: false,
        strings: AppStrings.en,
        enabledPrayers: {
          PrayerType.fajr: true,
          PrayerType.sunrise: false,
          PrayerType.dhuhr: true,
          PrayerType.asr: true,
          PrayerType.maghrib: true,
          PrayerType.isha: false,
        },
        prePrayerMinutes: 15,
        mutedEpochMs: mutedAsr,
      );

      // No Sunrise or Isha alerts at all.
      expect(alerts.any((a) => a.type == PrayerType.sunrise), isFalse);
      expect(alerts.any((a) => a.type == PrayerType.isha), isFalse);

      // Day 0 Dhuhr is at 12:30 -> pre-reminder (12:15) is in the past, main (12:30) is scheduled.
      final day0Dhuhr = alerts.where((a) =>
          a.type == PrayerType.dhuhr &&
          a.prayerEpochMs ==
              DateTime(2026, 12, 22, 12, 30).millisecondsSinceEpoch);
      expect(day0Dhuhr.length, 1);
      expect(day0Dhuhr.single.isPreReminder, isFalse);

      // Day 0 Asr is muted -> neither main nor pre-reminder is scheduled.
      expect(alerts.any((a) => a.prayerEpochMs == mutedAsr), isFalse);

      // Day 0 Maghrib (17:45) has both pre-reminder (17:30, id >= 200) and main (17:45, id < 80).
      final day0Maghrib = alerts
          .where((a) =>
              a.type == PrayerType.maghrib &&
              a.prayerEpochMs ==
                  DateTime(2026, 12, 22, 17, 45).millisecondsSinceEpoch)
          .toList();
      expect(day0Maghrib.length, 2);
      final pre = day0Maghrib.firstWhere((a) => a.isPreReminder);
      final main = day0Maghrib.firstWhere((a) => !a.isPreReminder);
      expect(pre.scheduledAt, DateTime(2026, 12, 22, 17, 30));
      expect(pre.id, greaterThanOrEqualTo(200));
      expect(main.id, lessThan(80));

      // All IDs are unique and capped at 8 days (days 8 and 9 excluded).
      expect(alerts.map((a) => a.id).toSet().length, alerts.length);
      expect(
        alerts.any((a) => a.scheduledAt.isAfter(DateTime(2026, 12, 30))),
        isFalse,
      );
    });

    testWidgets(
        'SettingsSheet Notifications toggles per-prayer chip and pre-prayer reminder',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': true,
        'minar_use_turkish': false,
      });
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SettingsSheet(controller: controller)),
      ));
      await tester.pump();

      await tester.tap(find.text('Notifications'));
      await tester.pump();

      expect(controller.isPrayerAlertEnabled(PrayerType.sunrise), isFalse);
      await tester.tap(find.text('Sunrise'));
      await tester.pump();
      expect(controller.isPrayerAlertEnabled(PrayerType.sunrise), isTrue);

      await tester.tap(find.text('Off'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15 min before').last);
      await tester.pumpAndSettle();
      expect(controller.prePrayerMinutes, 15);
    });
  });

  group('Alarm & Widget Health + Privacy-Safe Diagnostics', () {
    test('diagnostics report includes health data and excludes location/PII',
        () {
      final report = SystemHealthService.buildDiagnosticsReport(
        appVersion: '1.5.0',
        appBuild: 33,
        method: CalculationMethod.diyanet,
        locationMode: 'ip',
        autoLocation: true,
        appLanguage: 'en',
        notificationsEnabled: true,
        prayerAlerts: {
          for (final t in PrayerType.values) t: t != PrayerType.sunrise,
        },
        prePrayerMinutes: 10,
        pinnedNotificationEnabled: true,
        pinnedNotificationStyle: 'schedule',
        cachedDaysRemaining: 24,
        health: const SystemHealthSnapshot(
          notificationsEnabled: true,
          exactAlarmsAllowed: false,
          batteryOptimizationIgnored: false,
          backgroundRefreshScheduled: true,
          sdkInt: 35,
          osVersion: '15',
          deviceModel: 'Google Pixel 9',
          isPlayStore: true,
          isSupportedPlatform: true,
        ),
      );

      expect(report, contains('1.5.0 (build 33)'));
      expect(report, contains('Google Play'));
      expect(report, contains('Android 15 (SDK 35)'));
      expect(report, contains('24 day(s) remaining'));
      expect(report, contains('Pre-prayer reminder: 10m before'));
      expect(report, contains('Exact alarms: RESTRICTED'));
      expect(report, contains('Battery optimization: RESTRICTED'));
      expect(report, contains('Background refresh: SCHEDULED'));
      // Must never leak city, country, or coordinate-like data.
      expect(report.contains('SecretCity'), isFalse);
      expect(report.contains('SecretCountry'), isFalse);
      expect(report.contains('Tokyo'), isFalse);
    });

    testWidgets('About page copies privacy-safe diagnostics to clipboard',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
        'minar_city': 'PrivateTown',
        'minar_country': 'PrivateLand',
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      String? copiedText;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() =>
          messenger.setMockMethodCallHandler(SystemChannels.platform, null));

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SettingsSheet(controller: controller)),
      ));
      await tester.pump();

      await tester.tap(find.text('About & updates'));
      await tester.pump();
      await tester.ensureVisible(find.text('Copy Diagnostics'));
      await tester.tap(find.text('Copy Diagnostics'));
      await tester.pump();

      expect(copiedText, isNotNull);
      expect(copiedText, contains('Minar Diagnostics'));
      expect(copiedText, isNot(contains('PrivateTown')));
      expect(copiedText, isNot(contains('PrivateLand')));
    });
  });

  testWidgets('navy theme has the same localized label in both settings pages',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'minar_auto_location': false,
      'minar_notifications': false,
      'minar_app_language': 'da',
    });
    final controller = PrayerController(await StorageService.init());
    addTearDown(controller.dispose);
    final strings = controller.strings;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SettingsSheet(controller: controller)),
    ));
    await tester.pump();

    await tester.tap(find.text(strings.settingsWidgets));
    await tester.pump();
    expect(find.text(strings.widgetNavy), findsOneWidget);
    await tester.tap(find.byTooltip(strings.back));
    await tester.pump();
    await tester.tap(find.text(strings.settingsAppearance));
    await tester.pump();
    expect(find.text(strings.widgetNavy), findsOneWidget);
  });

  group('First-launch setup & upgrade migration', () {
    testWidgets('fresh install shows FirstLaunchSetupScreen and transitions',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      expect(storage.onboardingCompleted, isFalse);

      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MinarApp(controller: controller));
      await tester.pump();

      expect(find.byType(FirstLaunchSetupScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      expect(find.text('Welcome to Minar'), findsOneWidget);

      await controller.completeOnboarding(
        locationChoice: 'ip',
        method: CalculationMethod.mwl,
        enableNotifications: false,
      );
      await tester.pump();

      expect(storage.onboardingCompleted, isTrue);
      expect(controller.method, CalculationMethod.mwl);
      expect(controller.notificationsEnabled, isFalse);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('existing install with saved preferences skips onboarding',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_city': 'Copenhagen',
        'minar_country': 'Denmark',
      });
      final storage = await StorageService.init();
      expect(storage.onboardingCompleted, isTrue);

      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MinarApp(controller: controller));
      await tester.pump();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(FirstLaunchSetupScreen), findsNothing);
    });
  });

  group('Global calculation methods, madhhab, high-lat & minute offsets', () {
    test('AlAdhan query params encode method, school, and high-latitude rule',
        () {
      expect(CalculationMethod.karachi.id, 1);
      expect(CalculationMethod.singapore.id, 11);
      expect(CalculationMethod.uoif.id, 12);
      expect(CalculationMethod.moonsighting.id, 15);
      expect(CalculationMethod.jakim.id, 17);
      expect(CalculationMethod.kemenag.id, 20);
      expect(CalculationMethod.recommendedForCountry('Pakistan'),
          CalculationMethod.karachi);
      expect(CalculationMethod.recommendedForCountry('United States'),
          CalculationMethod.isna);
      expect(CalculationMethod.recommendedForCountry('United Kingdom'),
          CalculationMethod.moonsighting);
      expect(CalculationMethod.recommendedForCountry('Indonesia'),
          CalculationMethod.kemenag);
      expect(CalculationMethod.recommendedForCountry('Türkiye'),
          CalculationMethod.diyanet);

      final autoParams = AlAdhanService.buildQueryParams(
        method: CalculationMethod.karachi,
        asrMadhhab: AsrMadhhab.hanafi,
        highLatitudeRule: HighLatitudeRule.auto,
      );
      expect(autoParams['method'], '1');
      expect(autoParams['school'], '1');
      expect(autoParams.containsKey('latitudeAdjustmentMethod'), isFalse);

      final highLatParams = AlAdhanService.buildQueryParams(
        method: CalculationMethod.mwl,
        asrMadhhab: AsrMadhhab.standard,
        highLatitudeRule: HighLatitudeRule.angleBased,
      );
      expect(highLatParams['school'], '0');
      expect(highLatParams['latitudeAdjustmentMethod'], '3');
    });

    test('per-prayer minute offsets shift times cleanly and clamp to ±15m',
        () async {
      SharedPreferences.setMockInitialValues({'minar_auto_location': false});
      final storage = await StorageService.init();

      storage.setPrayerOffset(PrayerType.fajr, 40);
      storage.setPrayerOffset(PrayerType.maghrib, -40);
      expect(storage.prayerOffset(PrayerType.fajr), 15);
      expect(storage.prayerOffset(PrayerType.maghrib), -15);
      expect(storage.hasPrayerOffsets, isTrue);

      final raw = PrayerSchedule(
        city: 'London',
        country: 'United Kingdom',
        method: CalculationMethod.moonsighting,
        hijriDate: '1 Recep 1448 AH',
        gregorianDate: '23.12.2026',
        date: DateTime(2026, 12, 23),
        items: [
          PrayerItem(
            type: PrayerType.fajr,
            time: '05:55',
            dateTime: DateTime(2026, 12, 23, 5, 55),
          ),
          PrayerItem(
            type: PrayerType.maghrib,
            time: '16:02',
            dateTime: DateTime(2026, 12, 23, 16, 2),
          ),
        ],
      );
      final shifted = raw.withOffsets({
        PrayerType.fajr: 10,
        PrayerType.maghrib: -5,
      });
      expect(shifted.items[0].time, '06:05');
      expect(shifted.items[0].dateTime, DateTime(2026, 12, 23, 6, 5));
      expect(shifted.items[1].time, '15:57');
      expect(shifted.items[1].dateTime, DateTime(2026, 12, 23, 15, 57));
      // Raw schedule remains untouched.
      expect(raw.items[0].time, '05:55');

      storage.resetPrayerOffsets();
      expect(storage.hasPrayerOffsets, isFalse);
    });

    test('non-Diyanet methods default to non-Turkish names and English labels',
        () async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_method': CalculationMethod.karachi.id,
        'minar_app_language': 'en',
      });
      final storage = await StorageService.init();
      expect(storage.useTurkishNames, isFalse);
      expect(storage.pinnedLabels, 'english');

      storage.appLanguage = 'tr';
      expect(storage.useTurkishNames, isTrue);
    });

    testWidgets(
        'PrayerTile shows Arabic secondary instead of Turkish when useTurkish is false',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PrayerTile(
            item: PrayerItem(
              type: PrayerType.fajr,
              time: '05:30',
              dateTime: DateTime(2026, 12, 23, 5, 30),
            ),
            isNext: true,
            useTurkish: false,
            language: 'en',
          ),
        ),
      ));
      expect(find.text('Fajr'), findsOneWidget);
      expect(find.text('الفجر'), findsOneWidget);
      expect(find.text('İmsak'), findsNothing);
    });

    testWidgets(
        'SettingsSheet exposes madhhab, high-lat, and time adjustments with instant reset',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
        'minar_method': CalculationMethod.mwl.id,
      });
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SettingsSheet(controller: controller)),
      ));
      await tester.pump();

      await tester.tap(find.text('Location & prayer times'));
      await tester.pump();

      expect(find.text('Asr calculation (Madhhab)'), findsOneWidget);
      expect(find.text('High-latitude adjustment'), findsOneWidget);
      expect(find.text('Time adjustments'), findsOneWidget);

      await tester.ensureVisible(find.text('Time adjustments'));
      await tester.tap(find.text('Time adjustments'));
      await tester.pump();

      await tester.ensureVisible(find.byTooltip('+1 m Fajr'));
      await tester.tap(find.byTooltip('+1 m Fajr'));
      await tester.pump();
      expect(controller.prayerOffset(PrayerType.fajr), 1);
      expect(find.text('Adjusted'), findsOneWidget);

      await tester.ensureVisible(find.text('Reset'));
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(controller.hasPrayerOffsets, isFalse);
      expect(find.text('Off'), findsOneWidget);
    });
  });

  test('all 5 locales provide non-empty v1.5 strings', () {
    for (final code in ['en', 'tr', 'da', 'de', 'ar']) {
      final s = AppStrings.get(code);
      expect(s.prayerAlertsSection, isNotEmpty);
      expect(s.prePrayerMinutesLabel(15), isNotEmpty);
      expect(s.prePrayerReminderTitle('Fajr', 15), isNotEmpty);
      expect(s.prePrayerReminderBody('Fajr', '05:30'), isNotEmpty);
      expect(s.healthSectionTitle, isNotEmpty);
      expect(s.healthCachedDays(10), isNotEmpty);
      expect(s.copyDiagnostics, isNotEmpty);
      expect(s.onboardingTitle, isNotEmpty);
      expect(s.onboardingStart, isNotEmpty);
      expect(s.asrCalculation, isNotEmpty);
      expect(s.asrStandard, isNotEmpty);
      expect(s.asrHanafi, isNotEmpty);
      expect(s.highLatitudeRule, isNotEmpty);
      expect(s.timeAdjustments, isNotEmpty);
      expect(s.diyanetTemkinNote, isNotEmpty);
      expect(s.reset, isNotEmpty);
    }
  });
}
