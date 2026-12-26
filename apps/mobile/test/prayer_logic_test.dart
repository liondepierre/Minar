import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minar_mobile/l10n/app_strings.dart';
import 'package:minar_mobile/models/calculation_method.dart';
import 'package:minar_mobile/models/prayer_schedule.dart';
import 'package:minar_mobile/models/prayer_type.dart';
import 'package:minar_mobile/models/weekly_schedule.dart';
import 'package:minar_mobile/services/aladhan_service.dart';
import 'package:minar_mobile/services/geocoding_service.dart';
import 'package:minar_mobile/services/location_service.dart';
import 'package:minar_mobile/ui/theme.dart';
import 'package:minar_mobile/utils/hijri_events.dart';

void main() {
  group('Minar Core Prayer Logic Tests', () {
    test('Default calculation method is Diyanet (13)', () {
      expect(CalculationMethod.diyanet.id, 13);
      expect(CalculationMethod.fromId(null), CalculationMethod.diyanet);
      expect(CalculationMethod.fromId(13), CalculationMethod.diyanet);
      expect(CalculationMethod.fromId(3), CalculationMethod.mwl);
    });

    test('PrayerType supports Turkish and English names', () {
      expect(PrayerType.fajr.displayName(useTurkish: true), 'İmsak');
      expect(PrayerType.fajr.displayName(useTurkish: false), 'Fajr');
      expect(PrayerType.isha.displayName(useTurkish: true), 'Yatsı');
      expect(PrayerType.isha.displayName(useTurkish: false), 'Isha');
    });

    test('Next prayer calculates correctly mid-day', () {
      final baseDate = DateTime(2026, 10, 25, 12, 0); // 12:00 PM

      final items = [
        PrayerItem(
          type: PrayerType.fajr,
          time: '05:10',
          dateTime: DateTime(2026, 10, 25, 5, 10),
        ),
        PrayerItem(
          type: PrayerType.sunrise,
          time: '07:08',
          dateTime: DateTime(2026, 10, 25, 7, 8),
        ),
        PrayerItem(
          type: PrayerType.dhuhr,
          time: '12:12',
          dateTime: DateTime(2026, 10, 25, 12, 12),
        ),
        PrayerItem(
          type: PrayerType.asr,
          time: '14:30',
          dateTime: DateTime(2026, 10, 25, 14, 30),
        ),
        PrayerItem(
          type: PrayerType.maghrib,
          time: '17:07',
          dateTime: DateTime(2026, 10, 25, 17, 7),
        ),
        PrayerItem(
          type: PrayerType.isha,
          time: '18:51',
          dateTime: DateTime(2026, 10, 25, 18, 51),
        ),
      ];

      final schedule = PrayerSchedule(
        city: 'Tokyo',
        country: 'Japan',
        method: CalculationMethod.diyanet,
        hijriDate: '14 Cemaziyelevvel 1448 AH',
        gregorianDate: '25.10.2026',
        items: items,
      );

      // At 12:00, next should be Dhuhr at 12:12 (12m remaining)
      final next1 = schedule.nextPrayer(baseDate);
      expect(next1, isNotNull);
      expect(next1!.item.type, PrayerType.dhuhr);
      expect(next1.remaining.inMinutes, 12);
      expect(next1.isTomorrowFajr, false);

      // At 15:00, next should be Maghrib at 17:07
      final next2 = schedule.nextPrayer(DateTime(2026, 10, 25, 15, 0));
      expect(next2, isNotNull);
      expect(next2!.item.type, PrayerType.maghrib);
      expect(next2.remaining.inMinutes, 127);
    });

    test('After Isha, next prayer correctly transitions to Tomorrow Fajr', () {
      final afterIsha = DateTime(2026, 10, 25, 22, 0); // 10:00 PM

      final items = [
        PrayerItem(
          type: PrayerType.fajr,
          time: '05:10',
          dateTime: DateTime(2026, 10, 25, 5, 10),
        ),
        PrayerItem(
          type: PrayerType.sunrise,
          time: '07:08',
          dateTime: DateTime(2026, 10, 25, 7, 8),
        ),
        PrayerItem(
          type: PrayerType.dhuhr,
          time: '12:12',
          dateTime: DateTime(2026, 10, 25, 12, 12),
        ),
        PrayerItem(
          type: PrayerType.asr,
          time: '14:30',
          dateTime: DateTime(2026, 10, 25, 14, 30),
        ),
        PrayerItem(
          type: PrayerType.maghrib,
          time: '17:07',
          dateTime: DateTime(2026, 10, 25, 17, 7),
        ),
        PrayerItem(
          type: PrayerType.isha,
          time: '18:51',
          dateTime: DateTime(2026, 10, 25, 18, 51),
        ),
      ];

      final schedule = PrayerSchedule(
        city: 'Tokyo',
        country: 'Japan',
        method: CalculationMethod.diyanet,
        hijriDate: '14 Cemaziyelevvel 1448 AH',
        gregorianDate: '25.10.2026',
        items: items,
      );

      final next = schedule.nextPrayer(afterIsha);
      expect(next, isNotNull);
      expect(next!.item.type, PrayerType.fajr);
      expect(next.isTomorrowFajr, true);
      // From 22:00 to 05:10 tomorrow = 7 hours 10 mins = 430 mins
      expect(next.remaining.inMinutes, 430);
    });

    test('Schedule JSON serialization/deserialization roundtrip', () {
      final items = [
        PrayerItem(
          type: PrayerType.fajr,
          time: '05:10',
          dateTime: DateTime(2026, 10, 25, 5, 10),
        ),
      ];

      final original = PrayerSchedule(
        city: 'Tokyo',
        country: 'Japan',
        method: CalculationMethod.diyanet,
        hijriDate: '14 Cemaziyelevvel 1448 AH',
        gregorianDate: '25.10.2026',
        items: items,
      );

      final json = original.toJson();
      final restored = PrayerSchedule.fromJson(json);

      expect(restored.city, 'Tokyo');
      expect(restored.country, 'Japan');
      expect(restored.method, CalculationMethod.diyanet);
      expect(restored.items.first.time, '05:10');
    });

    test('City sanitization and validation rejects punctuation/gibberish', () {
      expect(GeocodingService.sanitize('  New   York  '), 'New York');
      expect(GeocodingService.isValidPlaceName('Ejstrupholm'), true);
      expect(GeocodingService.isValidPlaceName('  Tokyo  '), true);
      expect(GeocodingService.isValidPlaceName('Malmö'), true);
      expect(GeocodingService.isValidPlaceName('Tokyo ..dew.de.'), false);
      expect(GeocodingService.isValidPlaceName('Tokyo123'), false);
      expect(GeocodingService.isValidPlaceName('a'), false);
      expect(GeocodingService.normalize('Düsseldorf'), 'dusseldorf');
      expect(GeocodingService.countriesMatch('Turkey', 'Türkiye'), true);
    });

    test(
        'WeeklySchedule keeps active schedule for today while next prayer points to tomorrow after Isha',
        () {
      final todayDate =
          DateTime(2026, 11, 25, 20, 30); // 20:30 (past 18:02 Isha)

      final todayItems = [
        PrayerItem(
            type: PrayerType.fajr,
            time: '06:03',
            dateTime: DateTime(2026, 11, 25, 6, 3)),
        PrayerItem(
            type: PrayerType.sunrise,
            time: '08:13',
            dateTime: DateTime(2026, 11, 25, 8, 13)),
        PrayerItem(
            type: PrayerType.dhuhr,
            time: '12:15',
            dateTime: DateTime(2026, 11, 25, 12, 15)),
        PrayerItem(
            type: PrayerType.asr,
            time: '13:46',
            dateTime: DateTime(2026, 11, 25, 13, 46)),
        PrayerItem(
            type: PrayerType.maghrib,
            time: '16:08',
            dateTime: DateTime(2026, 11, 25, 16, 8)),
        PrayerItem(
            type: PrayerType.isha,
            time: '18:02',
            dateTime: DateTime(2026, 11, 25, 18, 2)),
      ];

      final tomorrowItems = [
        PrayerItem(
            type: PrayerType.fajr,
            time: '06:05',
            dateTime: DateTime(2026, 11, 26, 6, 5)),
        PrayerItem(
            type: PrayerType.sunrise,
            time: '08:15',
            dateTime: DateTime(2026, 11, 26, 8, 15)),
        PrayerItem(
            type: PrayerType.dhuhr,
            time: '12:15',
            dateTime: DateTime(2026, 11, 26, 12, 15)),
        PrayerItem(
            type: PrayerType.asr,
            time: '13:45',
            dateTime: DateTime(2026, 11, 26, 13, 45)),
        PrayerItem(
            type: PrayerType.maghrib,
            time: '16:06',
            dateTime: DateTime(2026, 11, 26, 16, 6)),
        PrayerItem(
            type: PrayerType.isha,
            time: '18:01',
            dateTime: DateTime(2026, 11, 26, 18, 1)),
      ];

      final todaySched = PrayerSchedule(
        city: 'Tokyo',
        country: 'Japan',
        method: CalculationMethod.diyanet,
        hijriDate: '16 Cemaziyelahir 1448',
        gregorianDate: '25.11.2026',
        items: todayItems,
      );

      final tomorrowSched = PrayerSchedule(
        city: 'Tokyo',
        country: 'Japan',
        method: CalculationMethod.diyanet,
        hijriDate: '17 Cemaziyelahir 1448',
        gregorianDate: '26.11.2026',
        items: tomorrowItems,
      );

      final weekly = WeeklySchedule(
        city: 'Tokyo',
        country: 'Japan',
        method: CalculationMethod.diyanet,
        days: [todaySched, tomorrowSched],
      );

      // At 20:30 (past Isha), effectiveSchedule keeps today's schedule until midnight
      final eff = weekly.effectiveSchedule(todayDate);
      expect(eff.gregorianDate, '25.11.2026');

      // But nextPrayer countdown transitions to tomorrow's Fajr
      final next = eff.nextPrayer(todayDate);
      expect(next?.isTomorrowFajr, true);
      expect(next?.item.time, '06:03');

      // At 12:00 (midday), effectiveSchedule is also today's schedule
      final midday = weekly.effectiveSchedule(DateTime(2026, 11, 25, 12, 0));
      expect(midday.gregorianDate, '25.11.2026');
      expect(midday.items.first.time, '06:03');

      expect(weekly.nextPrayer(DateTime(2026, 11, 25, 6, 2))?.item.type,
          PrayerType.fajr);
      expect(weekly.nextPrayer(DateTime(2026, 11, 25, 6, 3))?.item.type,
          PrayerType.sunrise);
      final tomorrowNext = weekly.nextPrayer(todayDate)!;
      expect(tomorrowNext.item.time, '06:05');
      expect(tomorrowNext.isTomorrowFajr, isTrue);
      expect(weekly.nextPrayer(DateTime(2026, 11, 26, 6, 6))?.item.type,
          PrayerType.sunrise);
      expect(weekly.nextPrayer(DateTime(2026, 11, 27, 8)), isNull);
      final withoutTomorrow = WeeklySchedule(
        city: weekly.city,
        country: weekly.country,
        method: weekly.method,
        days: [todaySched],
      );
      expect(withoutTomorrow.nextPrayer(todayDate), isNull);
    });

    test(
        'AppStrings provides correct weekday abbreviations across all languages',
        () {
      final tr = AppStrings.get('tr');
      expect(tr.weekdayShort(1), 'Pzt');
      expect(tr.weekdayShort(2), 'Sal');
      expect(tr.weekdayShort(5), 'Cum');
      expect(tr.weekdayShort(7), 'Paz');
      expect(tr.daySchedule('SAL 1'), 'SAL 1 VAKİTLERİ');
      expect(tr.day, 'Gün');

      final da = AppStrings.get('da');
      expect(da.weekdayShort(1), 'Man');
      expect(da.weekdayShort(7), 'Søn');
      expect(da.daySchedule('TIR 1'), 'TIR 1 TIDER');

      final en = AppStrings.get('en');
      expect(en.weekdayShort(1), 'Mon');
      expect(en.weekdayShort(7), 'Sun');
      expect(en.daySchedule('TUE 1'), 'TUE 1 SCHEDULE');
    });

    test('AppStrings supports all 7 zoom levels with Default (+8%)', () {
      final en = AppStrings.get('en');
      expect(en.compact, contains('Compact'));
      expect(en.standard, contains('Standard'));
      expect(en.defaultZoom, contains('Default'));
      expect(en.medium, contains('Medium'));
      expect(en.large, contains('Large'));
      expect(en.xlarge, contains('Extra Large'));
      expect(en.maxZoom, contains('Maximum'));

      final tr = AppStrings.get('tr');
      expect(tr.compact, contains('Kompakt'));
      expect(tr.defaultZoom, contains('Varsayılan'));
      expect(tr.large, contains('Büyük'));
    });

    test('Localizes countdown remaining and prayer types correctly', () {
      final next = NextPrayer(
        item: PrayerItem(
          type: PrayerType.fajr,
          time: '06:08',
          dateTime: DateTime(2026, 11, 29, 6, 8),
        ),
        remaining: const Duration(hours: 7, minutes: 48),
      );

      final en = AppStrings.get('en');
      expect(next.formatRemaining(en), '7h 48m');
      expect(en.remaining, 'remaining');

      final tr = AppStrings.get('tr');
      expect(next.formatRemaining(tr), '7 sa 48 dk');
      expect(tr.remaining, 'kaldı');
      expect(tr.inDuration('7 sa 48 dk'), '7 sa 48 dk kaldı');
      expect(tr.nextPrayerTitle, 'Sonraki vakit');

      expect(PrayerType.fajr.displayName(language: 'ar'), 'الفجر');
      expect(PrayerType.fajr.displayName(useTurkish: true), 'İmsak');
      expect(PrayerType.fajr.displayName(useTurkish: false), 'Fajr');
    });

    test('PrayerSchedule.nextPrayer preserves wall-clock Fajr across DST dates',
        () {
      // Spring-forward boundary (EU: 2026-03-29) and fall-back (EU: 2026-10-25).
      for (final date in [DateTime(2026, 3, 28), DateTime(2026, 10, 24)]) {
        final schedule = PrayerSchedule(
          city: 'Copenhagen',
          country: 'Denmark',
          method: CalculationMethod.diyanet,
          hijriDate: '1 Ramadan 1447 AH',
          gregorianDate: '${date.day}.${date.month}.${date.year}',
          items: [
            PrayerItem(
              type: PrayerType.fajr,
              time: '05:10',
              dateTime: DateTime(date.year, date.month, date.day, 5, 10),
            ),
            PrayerItem(
              type: PrayerType.isha,
              time: '21:00',
              dateTime: DateTime(date.year, date.month, date.day, 21, 0),
            ),
          ],
        );

        final afterIsha = DateTime(date.year, date.month, date.day, 22, 30);
        final next = schedule.nextPrayer(afterIsha)!;
        final expectedTomorrow =
            DateTime(date.year, date.month, date.day + 1, 5, 10);
        expect(next.isTomorrowFajr, isTrue);
        expect(next.item.dateTime, expectedTomorrow);
        expect(next.item.dateTime.hour, 5);
        expect(next.item.dateTime.minute, 10);
        expect(next.remaining, expectedTomorrow.difference(afterIsha));
      }
    });

    test('AlAdhanService safely parses polar "--:--" timings without throwing',
        () async {
      final now = DateTime.now();
      final service = AlAdhanService();
      final client = MockClient((req) async {
        if (!req.url.path.endsWith('/${now.year}/${now.month}')) {
          return http.Response(jsonEncode({'data': <Object>[]}), 200);
        }
        return http.Response(
          jsonEncode({
            'data': [
              {
                'timings': {
                  'Fajr': '--:--',
                  'Sunrise': '03:10 (CEST)',
                  'Dhuhr': '13:15 (CEST)',
                  'Asr': '18:00 (CEST)',
                  'Maghrib': '23:20 (CEST)',
                  'Isha': '--:--',
                },
                'date': {
                  'gregorian': {'day': '${now.day}'},
                  'hijri': {
                    'day': '15',
                    'month': {'en': 'Dhu al-Hijjah'},
                    'year': '1447',
                  },
                },
              },
            ],
          }),
          200,
        );
      });

      final weekly = await service.fetchWeeklyTimingsByCoordinates(
        latitude: 69.6492,
        longitude: 18.9553,
        city: 'Tromsø',
        country: 'Norway',
        method: CalculationMethod.mwl,
        client: client,
      );

      expect(weekly, isNotNull);
      expect(weekly!.days.length, 1);
      final items = weekly.days.first.items;
      expect(items.length, 4);
      expect(items.map((i) => i.type).toList(), [
        PrayerType.sunrise,
        PrayerType.dhuhr,
        PrayerType.asr,
        PrayerType.maghrib,
      ]);
      expect(items.first.time, '03:10');
    });

    test('AlAdhanService rounds request coordinates to 3 decimals', () async {
      final now = DateTime.now();
      Uri? capturedUri;
      final client = MockClient((req) async {
        capturedUri ??= req.url;
        return http.Response(
          jsonEncode({
            'data': [
              {
                'timings': {
                  'Fajr': '05:00',
                  'Sunrise': '06:30',
                  'Dhuhr': '12:30',
                  'Asr': '15:30',
                  'Maghrib': '18:00',
                  'Isha': '19:30',
                },
                'date': {
                  'gregorian': {'day': '${now.day}'},
                  'hijri': {
                    'day': '1',
                    'month': {'en': 'Rajab'},
                    'year': '1448',
                  },
                },
              },
            ],
          }),
          200,
        );
      });

      final service = AlAdhanService();
      await service.fetchWeeklyTimingsByCoordinates(
        latitude: 55.676098,
        longitude: 12.568337,
        city: 'Copenhagen',
        country: 'Denmark',
        method: CalculationMethod.mwl,
        client: client,
      );

      expect(capturedUri?.queryParameters['latitude'], '55.676');
      expect(capturedUri?.queryParameters['longitude'], '12.568');
    });

    test('MinarTheme maps all font preferences to offline system stacks', () {
      for (final font in MinarTheme.availableFonts) {
        final style = MinarTheme.fontTextStyle(font);
        final theme = MinarTheme.darkTheme(font);
        expect(theme, same(MinarTheme.darkTheme(font)));
        if (font == 'System Default') {
          expect(style.fontFamily, isNull);
        } else {
          expect(style.fontFamily, isNotNull);
          expect(style.fontFamilyFallback, isNotEmpty);
        }
      }
    });

    test('handles uppercase Turkish dotted I cleanly in PrayerType and HijriEvents',
        () {
      expect(PrayerType.fromKey('İmsak'), PrayerType.fajr);
      expect(PrayerType.fromKey('İMSAK'), PrayerType.fajr);
      expect(PrayerType.fromKey('İKİNDİ'), PrayerType.asr);
      expect(PrayerType.fromKey('ISHA'), PrayerType.isha);
      expect(PrayerType.fromKey('IMSAK'), PrayerType.fajr);

      final parsed = HijriEvents.parseHijriDate('1 ZİLHİCCE 1447 AH');
      expect(parsed, isNotNull);
      expect(parsed!.month, 12);
      expect(parsed.day, 1);
      expect(parsed.year, 1447);
    });

    test('WeeklySchedule.withOffsets shifts all items across days', () {
      final d1 = PrayerSchedule(
        city: 'Copenhagen',
        country: 'Denmark',
        method: CalculationMethod.mwl,
        hijriDate: '',
        gregorianDate: '01.05.2026',
        date: DateTime(2026, 5, 1),
        items: [
          PrayerItem(
            type: PrayerType.fajr,
            time: '04:00',
            dateTime: DateTime(2026, 5, 1, 4, 0),
          ),
          PrayerItem(
            type: PrayerType.maghrib,
            time: '20:30',
            dateTime: DateTime(2026, 5, 1, 20, 30),
          ),
        ],
      );
      final weekly = WeeklySchedule(
        city: 'Copenhagen',
        country: 'Denmark',
        method: CalculationMethod.mwl,
        days: [d1],
      );
      expect(weekly.withOffsets(const {}), same(weekly));

      final shifted = weekly.withOffsets(const {
        PrayerType.fajr: 10,
        PrayerType.maghrib: -5,
      });
      expect(shifted.days.first.items[0].time, '04:10');
      expect(shifted.days.first.items[1].time, '20:25');
    });

    test('AppStrings provides complete 5-locale Hijri month names incl. da/de',
        () {
      for (final code in ['en', 'tr', 'da', 'de', 'ar']) {
        final s = AppStrings.get(code);
        for (var month = 1; month <= 12; month++) {
          expect(s.hijriMonthName(month), isNotEmpty,
              reason: '$code month $month missing');
        }
        expect(s.settings, isNotEmpty);
        expect(s.nextPrayer, isNotEmpty);
        expect(s.qiblaTitle, isNotEmpty);
      }
      expect(AppStrings.de.hijriMonthName(12), 'Dhu l-Hiddscha');
      expect(AppStrings.da.hijriMonthName(9), 'Ramadan');
    });

    test('LocationService resolves IP providers with fallback', () async {
      final primary = MockClient((req) async {
        expect(req.url.host, 'free.freeipapi.com');
        return http.Response(
          jsonEncode({
            'cityName': 'Copenhagen',
            'countryName': 'Denmark',
            'latitude': 55.676,
            'longitude': 12.568,
          }),
          200,
        );
      });
      final r1 = await LocationService.detectLocation(client: primary);
      expect(r1?.city, 'Copenhagen');
      expect(r1?.country, 'Denmark');

      final fallback = MockClient((req) async {
        if (req.url.host == 'free.freeipapi.com') {
          return http.Response('err', 500);
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'city': 'Istanbul',
            'country': 'Türkiye',
            'latitude': 41.008,
            'longitude': 28.978,
          }),
          200,
        );
      });
      final r2 = await LocationService.detectCoarseDeviceLocation(
        client: fallback,
        isAndroid: false,
      );
      expect(r2.result?.city, 'Istanbul');

      final bothFail = MockClient((_) async => http.Response('err', 503));
      final r3 = await LocationService.detectCoarseDeviceLocation(
        client: bothFail,
        isAndroid: false,
      );
      expect(r3.result, isNull);
      expect(r3.errorMessage, isNotNull);
    });
  });
}
