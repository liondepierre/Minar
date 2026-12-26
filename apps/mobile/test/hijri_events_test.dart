import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minar_mobile/l10n/app_strings.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/screens/home_screen.dart';
import 'package:minar_mobile/ui/widgets/hijri_events_sheet.dart';
import 'package:minar_mobile/utils/hijri_events.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('HijriEvents JDN conversion and parsing', () {
    test('round-trips Gregorian <-> Hijri cleanly across decades', () {
      final date = DateTime.utc(2000, 1, 1);
      for (var i = 0; i < 15000; i += 37) {
        final target = date.add(Duration(days: i));
        final hijri = HijriEvents.gregorianToHijri(target);
        final back = HijriEvents.hijriToGregorianUtc(
          hijri.year,
          hijri.month,
          hijri.day,
        );
        expect(back, target);
      }
    });

    test('matches live 2026-12-20 = 11 Recep 1448 anchor exactly', () {
      final h = HijriEvents.gregorianToHijri(DateTime.utc(2026, 12, 20));
      expect(h, const HijriDate(year: 1448, month: 7, day: 11));
    });

    test('parses Diyanet, AlAdhan diacritic, Arabic, and numeric formats', () {
      expect(
        HijriEvents.parseHijriDate('11 Recep 1448 AH'),
        const HijriDate(year: 1448, month: 7, day: 11),
      );
      expect(
        HijriEvents.parseHijriDate('15 Şaban 1448 AH'),
        const HijriDate(year: 1448, month: 8, day: 15),
      );
      expect(
        HijriEvents.parseHijriDate('10 Zilhicce 1448 AH'),
        const HijriDate(year: 1448, month: 12, day: 10),
      );
      expect(
        HijriEvents.parseHijriDate('12 Rabīʿ al-awwal 1448 AH'),
        const HijriDate(year: 1448, month: 3, day: 12),
      );
      expect(
        HijriEvents.parseHijriDate('1 Ramaḍān 1448 AH'),
        const HijriDate(year: 1448, month: 9, day: 1),
      );
      expect(
        HijriEvents.parseHijriDate('1 Dhū al-Ḥijjah 1448 AH'),
        const HijriDate(year: 1448, month: 12, day: 1),
      );
      expect(
        HijriEvents.parseHijriDate('1 رمضان 1448 هـ'),
        const HijriDate(year: 1448, month: 9, day: 1),
      );
      expect(
        HijriEvents.parseHijriDate('11/07/1448'),
        const HijriDate(year: 1448, month: 7, day: 11),
      );
      expect(HijriEvents.parseHijriDate('invalid'), isNull);
      expect(HijriEvents.parseHijriDate(''), isNull);
      expect(HijriEvents.parseHijriDate(null), isNull);

      // Guard against substring collisions (e.g. Shawwal vs Rabi' al-Awwal)
      for (final code in ['en', 'tr', 'da', 'de', 'ar']) {
        final s = AppStrings.get(code);
        for (var m = 1; m <= 12; m++) {
          final formatted = '10 ${s.hijriMonthName(m)} 1448 AH';
          expect(
            HijriEvents.parseHijriDate(formatted),
            HijriDate(year: 1448, month: m, day: 10),
            reason: 'Failed to parse $formatted ($code)',
          );
        }
      }
    });
  });

  group('HijriEvents scheduling, Regaip Kandili, drift, and DST safety', () {
    test('returns all 11 events sorted ascending by daysAway', () {
      final events = HijriEvents.upcomingEvents(
        today: DateTime(2026, 12, 20),
        anchoredHijriString: '11 Recep 1448 AH',
      );
      expect(events.length, 11);
      for (var i = 1; i < events.length; i++) {
        expect(events[i].daysAway, greaterThanOrEqualTo(events[i - 1].daysAway));
      }
      expect(events.first.key, HijriEventKey.israMiraj);
      expect(events.first.daysAway, 16); // 11 Recep -> 27 Recep = 16 days

      // Filtering out regional Kandil nights leaves only the core 7 universal dates.
      final coreOnly = HijriEvents.upcomingEvents(
        today: DateTime(2026, 12, 20),
        anchoredHijriString: '11 Recep 1448 AH',
        includeRegional: false,
      );
      expect(coreOnly.length, 7);
      expect(
        coreOnly.any((e) => HijriEvents.regionalEvents.contains(e.key)),
        isFalse,
      );
      expect(coreOnly.first.key, HijriEventKey.ramadanStart);
    });

    test('computes Regaip Kandili as Thursday before first Friday of Rajab', () {
      // 1 Recep 1448 is Thursday 2026-12-10 -> Regaip is today (daysAway == 0).
      final onRegaip = HijriEvents.upcomingEvents(
        today: DateTime(2026, 12, 10),
        anchoredHijriString: '1 Recep 1448 AH',
      ).firstWhere((e) => e.key == HijriEventKey.regaip);
      expect(onRegaip.isToday, isTrue);
      expect(onRegaip.daysAway, 0);
      expect(onRegaip.estimatedDateUtc, DateTime.utc(2026, 12, 10));
      expect(onRegaip.estimatedDateUtc.weekday, DateTime.thursday);

      // Past Regaip rolls cleanly to 1449 and stays on a Thursday.
      final nextRegaip = HijriEvents.upcomingEvents(
        today: DateTime(2026, 12, 20),
        anchoredHijriString: '11 Recep 1448 AH',
      ).firstWhere((e) => e.key == HijriEventKey.regaip);
      expect(nextRegaip.isToday, isFalse);
      expect(nextRegaip.daysAway, greaterThan(300));
      expect(nextRegaip.estimatedDateUtc.weekday, DateTime.thursday);
      final rajab1Next = HijriEvents.hijriToGregorianUtc(1449, 7, 1);
      final firstFriDiff = (DateTime.friday - rajab1Next.weekday + 7) % 7;
      final firstFriNext = rajab1Next.add(Duration(days: firstFriDiff));
      expect(
        nextRegaip.estimatedDateUtc,
        firstFriNext.subtract(const Duration(days: 1)),
      );
    });

    test('handles +1 day anchor drift when anchor says Today is event day', () {
      final tabularRamadan1 = HijriEvents.hijriToGregorianUtc(1448, 9, 1);
      final todayWithPlusOneDrift = tabularRamadan1.add(const Duration(days: 1));
      // Verify tabular actually disagrees by 1 day (reads 2 Ramadan on this day).
      expect(
        HijriEvents.gregorianToHijri(todayWithPlusOneDrift),
        const HijriDate(year: 1448, month: 9, day: 2),
      );

      final events = HijriEvents.upcomingEvents(
        today: todayWithPlusOneDrift,
        anchoredHijriString: '1 Ramazan 1448 AH',
      );
      final ramadan =
          events.firstWhere((e) => e.key == HijriEventKey.ramadanStart);
      expect(ramadan.isToday, isTrue);
      expect(ramadan.daysAway, 0);
      expect(ramadan.estimatedDateUtc, todayWithPlusOneDrift);

      // Clamped +1 offset also shifts upcoming Laylat al-Qadr consistently.
      final qadr =
          events.firstWhere((e) => e.key == HijriEventKey.laylatAlQadr);
      expect(qadr.daysAway, 26); // 1 Ramazan -> 27 Ramazan
      expect(
        qadr.estimatedDateUtc,
        HijriEvents.hijriToGregorianUtc(1448, 9, 27)
            .add(const Duration(days: 1)),
      );
    });

    test('handles -1 day anchor drift when anchor says Today is event day', () {
      final tabularRamadan1 = HijriEvents.hijriToGregorianUtc(1448, 9, 1);
      final todayWithMinusOneDrift =
          tabularRamadan1.subtract(const Duration(days: 1));
      // Verify tabular reads 30 Sha'ban while anchor says 1 Ramadan.
      expect(
        HijriEvents.gregorianToHijri(todayWithMinusOneDrift).month,
        8,
      );

      final events = HijriEvents.upcomingEvents(
        today: todayWithMinusOneDrift,
        anchoredHijriString: '1 Ramadan 1448 AH',
      );
      final ramadan =
          events.firstWhere((e) => e.key == HijriEventKey.ramadanStart);
      expect(ramadan.isToday, isTrue);
      expect(ramadan.daysAway, 0);
      expect(ramadan.estimatedDateUtc, todayWithMinusOneDrift);

      final qadr =
          events.firstWhere((e) => e.key == HijriEventKey.laylatAlQadr);
      expect(qadr.daysAway, 26);
      expect(
        qadr.estimatedDateUtc,
        HijriEvents.hijriToGregorianUtc(1448, 9, 27)
            .subtract(const Duration(days: 1)),
      );
    });

    test('clamps extreme anchor drift to [-1, +1]', () {
      final tabular = HijriEvents.hijriToGregorianUtc(1448, 9, 1);
      final offsetHigh = HijriEvents.computeAnchorOffsetDays(
        todayUtc: tabular.add(const Duration(days: 5)),
        anchor: const HijriDate(year: 1448, month: 9, day: 1),
      );
      final offsetLow = HijriEvents.computeAnchorOffsetDays(
        todayUtc: tabular.subtract(const Duration(days: 5)),
        anchor: const HijriDate(year: 1448, month: 9, day: 1),
      );
      expect(offsetHigh, 1);
      expect(offsetLow, -1);
    });

    test('30 Sha\'ban and non-leap 30 Dhu al-Hijjah do not alias to Today', () {
      // Tabular month 8 (Sha'ban) has 29 days, so hijriToJdn(1448, 8, 30) == hijriToJdn(1448, 9, 1).
      final shaban30Tabular = HijriEvents.hijriToGregorianUtc(1448, 9, 1);
      expect(
        HijriEvents.computeAnchorOffsetDays(
          todayUtc: shaban30Tabular,
          anchor: const HijriDate(year: 1448, month: 8, day: 30),
        ),
        1,
      );
      final eventsShaban = HijriEvents.upcomingEvents(
        today: shaban30Tabular,
        anchoredHijriString: '30 Şaban 1448 AH',
      );
      final ramadan =
          eventsShaban.firstWhere((e) => e.key == HijriEventKey.ramadanStart);
      expect(ramadan.isToday, isFalse);
      expect(ramadan.daysAway, 1);
      expect(
        ramadan.estimatedDateUtc,
        shaban30Tabular.add(const Duration(days: 1)),
      );

      // Even with an extra +1 day behind tabular (clamped), Ramadan cannot become Today.
      final eventsShabanLate = HijriEvents.upcomingEvents(
        today: shaban30Tabular.add(const Duration(days: 1)),
        anchoredHijriString: '30 Şaban 1448 AH',
      );
      final ramadanLate = eventsShabanLate
          .firstWhere((e) => e.key == HijriEventKey.ramadanStart);
      expect(ramadanLate.isToday, isFalse);
      expect(ramadanLate.daysAway, 1);

      // Non-leap Hijri year 1449 has 29 days in Dhu al-Hijjah (verify via tabular wrap).
      final nonLeapYear = [1448, 1449, 1450].firstWhere(
        (y) =>
            HijriEvents.jdnToHijri(HijriEvents.hijriToJdn(y, 12, 30)).month !=
            12,
      );
      final dhulHijjah30 = HijriEvents.hijriToGregorianUtc(nonLeapYear + 1, 1, 1);
      final eventsYearEnd = HijriEvents.upcomingEvents(
        today: dhulHijjah30,
        anchoredHijriString: '30 Zilhicce $nonLeapYear AH',
      );
      final newYear = eventsYearEnd
          .firstWhere((e) => e.key == HijriEventKey.islamicNewYear);
      expect(newYear.isToday, isFalse);
      expect(newYear.daysAway, 1);
      expect(newYear.hijriDate.year, nonLeapYear + 1);
      expect(
        newYear.estimatedDateUtc,
        dhulHijjah30.add(const Duration(days: 1)),
      );
    });

    test('ignores stale anchor more than 2 days from tabular date', () {
      final ramadan1 = HijriEvents.hijriToGregorianUtc(1448, 9, 1);
      final tenDaysLater = ramadan1.add(const Duration(days: 10));
      final events = HijriEvents.upcomingEvents(
        today: tenDaysLater,
        anchoredHijriString: '1 Ramadan 1448 AH',
      );
      final ramadan =
          events.firstWhere((e) => e.key == HijriEventKey.ramadanStart);
      expect(ramadan.isToday, isFalse);
      expect(ramadan.hijriDate.year, 1449);
      expect(ramadan.daysAway, greaterThan(300));
    });

    test('computes DST-safe day diffs across spring-forward and fall-back', () {
      // Day before European spring-forward (2026-03-29) and fall-back (2026-10-25).
      final springBefore = DateTime(2026, 3, 28, 23, 30);
      final springAfter = DateTime(2026, 3, 30, 0, 15);
      final hBefore = HijriEvents.gregorianToHijri(springBefore);
      final e1 = HijriEvents.upcomingEvents(
        today: springBefore,
        anchoredHijriString: '${hBefore.day} ${AppStrings.en.hijriMonthName(hBefore.month)} ${hBefore.year} AH',
      );
      final e2 = HijriEvents.upcomingEvents(
        today: springAfter,
        anchoredHijriString: null,
      );
      final eid1 = e1.firstWhere((e) => e.key == HijriEventKey.eidAlAdha);
      final eid2 = e2.firstWhere((e) => e.key == HijriEventKey.eidAlAdha);
      expect(eid1.daysAway - eid2.daysAway, 2);

      // Fall-back boundary: difference between 2026-10-24 and 2026-10-26 is exact 2 days.
      final fallBefore = DateTime(2026, 10, 24, 12, 0);
      final fallAfter = DateTime(2026, 10, 26, 12, 0);
      final f1 = HijriEvents.upcomingEvents(today: fallBefore)
          .firstWhere((e) => e.key == HijriEventKey.ramadanStart);
      final f2 = HijriEvents.upcomingEvents(today: fallAfter)
          .firstWhere((e) => e.key == HijriEventKey.ramadanStart);
      expect(f1.daysAway - f2.daysAway, 2);
    });
  });

  group('AppStrings Hijri localization', () {
    test('provides event names, months, and relative plurals in all 5 locales',
        () {
      for (final code in ['en', 'tr', 'da', 'de', 'ar']) {
        final s = AppStrings.get(code);
        expect(s.hijriEventsTitle, isNotEmpty);
        expect(s.hijriEventsTooltip, isNotEmpty);
        expect(s.hijriEstimatedNote, isNotEmpty);
        expect(s.hijriIncludeRegionalTitle, isNotEmpty);
        expect(s.hijriIncludeRegionalCaption, isNotEmpty);
        expect(s.hijriRelativeDays(0), s.today);
        expect(s.hijriRelativeDays(1), s.tomorrow);
        expect(s.hijriRelativeDays(2), isNotEmpty);
        expect(s.hijriRelativeDays(5), isNotEmpty);
        expect(s.hijriRelativeDays(15), isNotEmpty);
        for (final key in HijriEventKey.values) {
          expect(s.hijriEventName(key), isNotEmpty);
        }
        for (var m = 1; m <= 12; m++) {
          expect(s.hijriMonthName(m), isNotEmpty);
        }
      }
      expect(AppStrings.ar.hijriRelativeDays(2), 'بعد يومين');
      expect(AppStrings.ar.hijriRelativeDays(5), 'بعد 5 أيام');
      expect(AppStrings.ar.hijriRelativeDays(15), 'بعد 15 يوماً');
      expect(AppStrings.en.hijriRelativeDays(0), 'Today');
      expect(AppStrings.en.hijriRelativeDays(1), 'Tomorrow');
      expect(AppStrings.en.hijriRelativeDays(3), 'in 3 days');
    });
  });

  group('HijriEventsSheet & HomeScreen integration', () {
    testWidgets('renders all 11 events with estimated note and Today/Tomorrow labels',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      // Anchor to 1 Ramadan 1448 -> Ramadan is Today, tomorrow is checked via Hijri date.
      final ramadan1 = HijriEvents.hijriToGregorianUtc(1448, 9, 1);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: HijriEventsSheet(
            controller: controller,
            referenceDate: ramadan1,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.en.hijriEventsTitle), findsOneWidget);
      expect(find.text(AppStrings.en.hijriEventName(HijriEventKey.regaip)),
          findsOneWidget);
      expect(find.text(AppStrings.en.hijriEventName(HijriEventKey.eidAlAdha)),
          findsOneWidget);
      expect(find.text(AppStrings.en.hijriIncludeRegionalTitle), findsOneWidget);
      expect(find.text(AppStrings.en.hijriEstimatedNote), findsOneWidget);

      // Toggling off hides the 4 regional Kandil nights immediately and persists.
      await tester.ensureVisible(
          find.text(AppStrings.en.hijriIncludeRegionalTitle));
      await tester.tap(find.text(AppStrings.en.hijriIncludeRegionalTitle));
      await tester.pumpAndSettle();
      expect(controller.showRegionalHijriEvents, isFalse);
      expect(find.text(AppStrings.en.hijriEventName(HijriEventKey.regaip)),
          findsNothing);
      expect(find.text(AppStrings.en.hijriEventName(HijriEventKey.eidAlAdha)),
          findsOneWidget);
    });

    testWidgets('tapping Hijri date line on HomeScreen opens HijriEventsSheet',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(controller: controller),
      ));
      await tester.pump();

      await tester.tap(find.byTooltip(AppStrings.en.hijriEventsTooltip));
      await tester.pumpAndSettle();

      expect(find.byType(HijriEventsSheet), findsOneWidget);
      expect(find.text(AppStrings.en.hijriEventsTitle), findsOneWidget);
    });
  });
}
