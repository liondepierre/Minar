import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:minar_mobile/l10n/app_strings.dart';
import 'package:minar_mobile/models/calculation_method.dart';
import 'package:minar_mobile/models/prayer_schedule.dart';
import 'package:minar_mobile/models/prayer_type.dart';
import 'package:minar_mobile/services/notification_service.dart';
import 'package:minar_mobile/services/widget_service.dart';

void main() {
  final day = DateTime(2026, 11, 29);
  PrayerItem item(PrayerType type, int h, int m) => PrayerItem(
        type: type,
        time: '${'$h'.padLeft(2, '0')}:${'$m'.padLeft(2, '0')}',
        dateTime: day.add(Duration(hours: h, minutes: m)),
      );
  final items = [
    item(PrayerType.fajr, 6, 5),
    item(PrayerType.sunrise, 7, 38),
    item(PrayerType.dhuhr, 12, 14),
    item(PrayerType.asr, 14, 32),
    item(PrayerType.maghrib, 16, 51),
    item(PrayerType.isha, 18, 19),
  ];
  final schedule = PrayerSchedule(
    city: 'Copenhagen',
    country: 'Denmark',
    method: CalculationMethod.diyanet,
    hijriDate: '18 Jumada II 1448 AH',
    gregorianDate: '29.11.2026',
    items: items,
    date: day,
  );

  setUpAll(() => initializeDateFormatting('en'));

  test('Horizon next-prayer payload has neighbours and progress', () {
    final now = day.add(const Duration(hours: 13, minutes: 23));
    final payload = widgetPayload(
      schedule: schedule,
      nextPrayer: schedule.nextPrayer(now),
      useTurkish: false,
      strings: AppStrings.en,
      now: now,
      appTheme: 'emerald',
      appAccent: 'rose',
      widgetStyle: 'transparent',
      showHeader: false,
      textSize: 'large',
      widgetFont: 'serif',
    );
    expect(payload['appTheme'], 'emerald');
    expect(payload['appAccent'], 'rose');
    expect(payload['widgetStyle'], 'transparent');
    expect(payload['showHeader'], false);
    expect(payload['textSize'], 'large');
    expect(payload['widgetFont'], 'serif');
    expect((payload['prefs'] as Map)['font'], 'serif');
    expect(payload['nextName'], 'Asr');
    expect(payload['nextArabic'], 'العصر');
    expect(payload['nextLabel'], 'NEXT PRAYER');
    expect(payload['nextRemaining'], 'in 1h 9m');
    expect(payload['previousPrayer'], 'Dhuhr 12:14');
    expect(payload['followingPrayer'], 'Maghrib 16:51');
    expect(payload['progress'], 50);
    expect(payload['hijriShort'], '18 Jumada II');
    expect(payload['dateShort'], '29 Nov');
    expect(payload['todayLabel'], "Today's prayers");
    final prayers = payload['prayers'] as List;
    expect(prayers.where((p) => (p as Map)['isNext'] == true).length, 1);
    expect(payload['location'], 'Copenhagen, Denmark');
    expect(payload['gregorianDate'], '29.11.2026');
    expect(payload['hijriDate'], '18 Jumada II 1448 AH');
    expect(payload['method'], 'Diyanet (Türkiye / Europe)');
    expect(prayers[3], containsPair('id', 'asr'));
    expect(prayers[3], containsPair('tr', 'İkindi'));
    expect(prayers[3], containsPair('en', 'Asr'));
    expect(prayers[3], containsPair('ar', 'العصر'));
    expect(prayers[3],
        containsPair('timestamp', items[3].dateTime.millisecondsSinceEpoch));
  });

  test('After Isha, payload points from Isha to tomorrow Fajr', () {
    final now = day.add(const Duration(hours: 22));
    final payload = widgetPayload(
      schedule: schedule,
      nextPrayer: schedule.nextPrayer(now),
      useTurkish: false,
      strings: AppStrings.en,
      now: now,
    );
    expect(payload['nextLabel'], 'NEXT PRAYER');
    expect(payload['previousPrayer'], 'Isha 18:19');
    expect(payload['followingPrayer'], '');
    expect(payload['progress'], inInclusiveRange(0, 100));
  });

  test('widget payload includes actual next-day times and preferences', () {
    final tomorrow = day.add(const Duration(days: 1));
    final tomorrowItems = [
      PrayerItem(
          type: PrayerType.fajr,
          time: '06:12',
          dateTime: tomorrow.add(const Duration(hours: 6, minutes: 12))),
      PrayerItem(
          type: PrayerType.sunrise,
          time: '07:41',
          dateTime: tomorrow.add(const Duration(hours: 7, minutes: 41))),
    ];
    final tomorrowSchedule = PrayerSchedule(
      city: schedule.city,
      country: schedule.country,
      method: schedule.method,
      hijriDate: '19 Jumada II 1448 AH',
      gregorianDate: '30.11.2026',
      items: tomorrowItems,
      date: tomorrow,
    );
    final now = day.add(const Duration(hours: 22));
    final payload = widgetPayload(
      schedule: schedule,
      nextPrayer: NextPrayer(
        item: tomorrowItems.first,
        remaining: tomorrowItems.first.dateTime.difference(now),
        isTomorrowFajr: true,
      ),
      useTurkish: true,
      strings: AppStrings.en,
      now: now,
      widgetStyle: 'glass',
      widgetAccent: 'rose',
      textSize: 'maximum',
      showDualLabels: true,
      showArabic: false,
      showHijri: false,
      days: [schedule, tomorrowSchedule],
    );
    final prefs = payload['prefs'] as Map;
    expect(prefs['theme'], 'glass');
    expect(prefs['accent'], 'rose');
    expect(prefs['textSize'], 'maximum');
    expect(prefs['showDualLabels'], isTrue);
    expect(prefs['showArabic'], isFalse);
    expect(prefs['showHijri'], isFalse);
    final days = payload['days'] as List;
    final prayers = (days[1] as Map)['prayers'] as List;
    expect(prayers.first['time'], '06:12');
    expect(prayers.first['remaining'], 'in 8h 12m');
    expect(prayers.first['progressPct'], inInclusiveRange(1, 99));
    expect(prayers[1]['progressPct'], 0);
  });

  test('Pinned timetable includes all six localized prayers', () {
    final now = day.add(const Duration(hours: 13, minutes: 23));
    final payload = pinnedNotificationPayload(
      schedule,
      schedule.nextPrayer(now)!,
      useTurkish: true,
      strings: AppStrings.tr,
      style: 'schedule',
    );
    expect(payload['style'], 'schedule');
    expect(payload['names'],
        ['İmsak', 'Güneş', 'Öğle', 'İkindi', 'Akşam', 'Yatsı']);
    expect(payload['times'],
        ['06:05', '07:38', '12:14', '14:32', '16:51', '18:19']);
    expect(payload['nextIndex'], 3);
    expect(
        payload['nextPrayerEpochMs'], items[3].dateTime.millisecondsSinceEpoch);
    expect(payload['labelFormat'], 'dual');
    final days = payload['days'] as List;
    final prayers = (days.first as Map)['prayers'] as List;
    expect(prayers[3], containsPair('alertId', 3));
    expect(prayers[3], containsPair('en', 'Asr'));
  });

  test('widget appearance choices are included in the native payload', () {
    final now = day.add(const Duration(hours: 13));
    final payload = widgetPayload(
      schedule: schedule,
      nextPrayer: schedule.nextPrayer(now),
      useTurkish: true,
      strings: AppStrings.en,
      now: now,
      widgetStyle: 'burgundy',
      widgetAccent: 'blue',
      textSize: 'huge',
    );
    final prefs = payload['prefs'] as Map;
    expect(prefs['theme'], 'burgundy');
    expect(prefs['accent'], 'blue');
    expect(prefs['textSize'], 'huge');

    final transparent = widgetPayload(
      schedule: schedule,
      nextPrayer: schedule.nextPrayer(now),
      useTurkish: false,
      strings: AppStrings.en,
      now: now,
      widgetStyle: 'transparent',
    );
    expect((transparent['prefs'] as Map)['theme'], 'transparent');
  });
}
