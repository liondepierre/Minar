import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minar_mobile/l10n/app_strings.dart';
import 'package:minar_mobile/models/calculation_method.dart';
import 'package:minar_mobile/models/prayer_schedule.dart';
import 'package:minar_mobile/models/prayer_type.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/widgets/countdown_card.dart';
import 'package:minar_mobile/ui/widgets/kerahat_sheet.dart';
import 'package:minar_mobile/ui/widgets/settings_sheet.dart';
import 'package:minar_mobile/utils/kerahat_times.dart';
import 'package:shared_preferences/shared_preferences.dart';

PrayerSchedule _schedule({
  required DateTime sunrise,
  required DateTime dhuhr,
  required DateTime asr,
  required DateTime maghrib,
}) {
  return PrayerSchedule(
    city: 'Test',
    country: 'Testland',
    method: CalculationMethod.diyanet,
    hijriDate: '1 Recep 1448 AH',
    gregorianDate: '10.12.2026',
    date: DateTime(sunrise.year, sunrise.month, sunrise.day),
    items: [
      PrayerItem(
        type: PrayerType.fajr,
        time: '06:00',
        dateTime: DateTime(sunrise.year, sunrise.month, sunrise.day, 6, 0),
      ),
      PrayerItem(
        type: PrayerType.sunrise,
        time: KerahatTimes.formatTime(sunrise),
        dateTime: sunrise,
      ),
      PrayerItem(
        type: PrayerType.dhuhr,
        time: KerahatTimes.formatTime(dhuhr),
        dateTime: dhuhr,
      ),
      PrayerItem(
        type: PrayerType.asr,
        time: KerahatTimes.formatTime(asr),
        dateTime: asr,
      ),
      PrayerItem(
        type: PrayerType.maghrib,
        time: KerahatTimes.formatTime(maghrib),
        dateTime: maghrib,
      ),
      PrayerItem(
        type: PrayerType.isha,
        time: '19:30',
        dateTime: DateTime(sunrise.year, sunrise.month, sunrise.day, 19, 30),
      ),
    ],
  );
}

void main() {
  group('KerahatTimes calculation & boundary semantics', () {
    final day = DateTime(2026, 6, 15);
    final schedule = _schedule(
      sunrise: DateTime(2026, 6, 15, 5, 30),
      dhuhr: DateTime(2026, 6, 15, 13, 0),
      asr: DateTime(2026, 6, 15, 17, 0),
      maghrib: DateTime(2026, 6, 15, 20, 30),
    );

    test('computes all 3 standard Diyanet/Hanafi windows', () {
      final windows = KerahatTimes.windowsFor(schedule);
      expect(windows.length, 3);

      expect(windows[0].type, KerahatWindowType.afterSunrise);
      expect(windows[0].start, DateTime(2026, 6, 15, 5, 30));
      expect(windows[0].end, DateTime(2026, 6, 15, 6, 15));

      expect(windows[1].type, KerahatWindowType.beforeDhuhr);
      expect(windows[1].start, DateTime(2026, 6, 15, 12, 45));
      expect(windows[1].end, DateTime(2026, 6, 15, 13, 0));

      expect(windows[2].type, KerahatWindowType.beforeMaghrib);
      expect(windows[2].start, DateTime(2026, 6, 15, 19, 45));
      expect(windows[2].end, DateTime(2026, 6, 15, 20, 30));
    });

    test('enforces half-open [start, end) semantics across all 3 windows', () {
      // 1. After Sunrise: [05:30, 06:15)
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 5, 29, 59)),
        isNull,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 5, 30, 0))
            ?.type,
        KerahatWindowType.afterSunrise,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 6, 14, 59))
            ?.type,
        KerahatWindowType.afterSunrise,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 6, 15, 0)),
        isNull,
      );

      // 2. Before Dhuhr: [12:45, 13:00)
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 12, 44, 59)),
        isNull,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 12, 45, 0))
            ?.type,
        KerahatWindowType.beforeDhuhr,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 12, 59, 59))
            ?.type,
        KerahatWindowType.beforeDhuhr,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 13, 0, 0)),
        isNull,
      );

      // 3. Before Maghrib: [19:45, 20:30)
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 19, 44, 59)),
        isNull,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 19, 45, 0))
            ?.type,
        KerahatWindowType.beforeMaghrib,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 20, 29, 59))
            ?.type,
        KerahatWindowType.beforeMaghrib,
      );
      expect(
        KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 20, 30, 0)),
        isNull,
      );

      // Inactive midday & night times return null.
      expect(KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 9, 0)),
          isNull);
      expect(KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 15, 0)),
          isNull);
      expect(KerahatTimes.activeWindow(schedule, DateTime(2026, 6, 15, 22, 0)),
          isNull);
    });

    test('computes remaining duration accurately when active', () {
      final now = DateTime(2026, 6, 15, 5, 57);
      final active = KerahatTimes.activeWindow(schedule, now)!;
      expect(active.remainingFrom(now), const Duration(minutes: 18));
      expect(
        active.remainingFrom(DateTime(2026, 6, 15, 6, 15)),
        isNull,
      );
    });

    test('clamps high-latitude short winter days without overlap', () {
      final tightDay = _schedule(
        sunrise: DateTime(day.year, 12, 21, 9, 0),
        dhuhr: DateTime(day.year, 12, 21, 9, 40), // 40m gap -> clamp Sunrise end
        asr: DateTime(day.year, 12, 21, 10, 10),
        maghrib: DateTime(day.year, 12, 21, 10, 30), // 20m gap -> clamp pre-Maghrib
      );
      final windows = KerahatTimes.windowsFor(tightDay);
      expect(windows.length, 3);
      expect(windows[0].end, DateTime(day.year, 12, 21, 9, 25));
      expect(windows[1].start, DateTime(day.year, 12, 21, 9, 25));
      expect(windows[1].end, DateTime(day.year, 12, 21, 9, 40));
      expect(windows[2].start, DateTime(day.year, 12, 21, 10, 10));
      expect(windows[2].end, DateTime(day.year, 12, 21, 10, 30));

      // Ultra-short gap omits zero-length post-Sunrise and pre-Maghrib windows.
      final extremeDay = _schedule(
        sunrise: DateTime(day.year, 12, 21, 9, 0),
        dhuhr: DateTime(day.year, 12, 21, 9, 10),
        asr: DateTime(day.year, 12, 21, 9, 20),
        maghrib: DateTime(day.year, 12, 21, 9, 20),
      );
      final extremeWindows = KerahatTimes.windowsFor(extremeDay);
      expect(extremeWindows.length, 1);
      expect(extremeWindows.first.type, KerahatWindowType.beforeDhuhr);
      expect(extremeWindows.first.start, DateTime(day.year, 12, 21, 9, 0));
      expect(extremeWindows.first.end, DateTime(day.year, 12, 21, 9, 10));

      expect(KerahatTimes.windowsFor(null), isEmpty);
      expect(KerahatTimes.activeWindow(null, DateTime(2026, 12, 21)), isNull);
    });
  });

  group('AppStrings Kerahat localization', () {
    test('provides non-empty strings in all 5 locales', () {
      for (final code in ['en', 'tr', 'da', 'de', 'ar']) {
        final s = AppStrings.get(code);
        expect(s.kerahatSettingTitle, isNotEmpty);
        expect(s.kerahatSettingCaption, isNotEmpty);
        expect(s.kerahatSettingCaption.toLowerCase(), isNot(contains('quiet pill')));
        expect(s.kerahatSheetTitle, isNotEmpty);
        expect(s.kerahatViewTimes, isNotEmpty);
        expect(s.kerahatActiveNow, isNotEmpty);
        expect(s.kerahatNoWindows, isNotEmpty);
        expect(s.kerahatFootnote, isNotEmpty);
        expect(s.kerahatActivePill(const Duration(minutes: 18)), isNotEmpty);
        expect(s.kerahatActivePill(const Duration(seconds: 25)), isNotEmpty);
        for (final type in KerahatWindowType.values) {
          expect(s.kerahatWindowLabel(type), isNotEmpty);
        }
      }
      expect(
        AppStrings.tr.kerahatWindowLabel(KerahatWindowType.afterSunrise),
        'Güneş sonrası',
      );
      expect(
        AppStrings.tr.kerahatWindowLabel(KerahatWindowType.beforeDhuhr),
        'İstiva (Öğle öncesi)',
      );
      expect(
        AppStrings.tr.kerahatWindowLabel(KerahatWindowType.beforeMaghrib),
        'Akşam öncesi',
      );
    });
  });

  group('Kerahat UI & Settings integration', () {
    testWidgets('CountdownCard hides pill when inactive and opens sheet when active',
        (tester) async {
      final next = NextPrayer(
        item: PrayerItem(
          type: PrayerType.dhuhr,
          time: '12:22',
          dateTime: DateTime(2026, 12, 20, 12, 22),
        ),
        remaining: const Duration(hours: 2, minutes: 10),
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CountdownCard(
            nextPrayer: next,
            useTurkish: false,
            strings: AppStrings.en,
          ),
        ),
      ));
      expect(find.textContaining('Kerahat'), findsNothing);

      var tapped = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CountdownCard(
            nextPrayer: next,
            useTurkish: false,
            strings: AppStrings.en,
            activeKerahatRemaining: const Duration(minutes: 18),
            onKerahatTap: () => tapped++,
          ),
        ),
      ));
      final pill = find.textContaining('Kerahat · ends in 18m');
      expect(pill, findsOneWidget);
      await tester.tap(pill);
      expect(tapped, 1);
    });

    testWidgets('Setting defaults to OFF, persists, and previews KerahatSheet',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
      });
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      expect(storage.kerahatEnabled, isFalse);
      expect(controller.kerahatEnabled, isFalse);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SettingsSheet(controller: controller)),
      ));
      await tester.pump();

      await tester.tap(find.text(AppStrings.en.settingsLocation));
      await tester.pump();

      expect(find.text(AppStrings.en.kerahatSettingTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.en.kerahatSettingTitle));
      await tester.pump();
      expect(controller.kerahatEnabled, isTrue);
      expect(storage.kerahatEnabled, isTrue);

      await tester.tap(find.byTooltip(AppStrings.en.kerahatViewTimes));
      await tester.pumpAndSettle();
      expect(find.byType(KerahatSheet), findsOneWidget);
      expect(find.text(AppStrings.en.kerahatSheetTitle), findsOneWidget);
      expect(find.text(AppStrings.en.kerahatFootnote), findsOneWidget);
    });
  });
}
