import 'dart:io';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../l10n/app_strings.dart';
import '../models/prayer_schedule.dart';

class WidgetService {
  static const MethodChannel _channel = MethodChannel('com.minar.app/widget');

  static Future<void> updateWidgets({
    required PrayerSchedule schedule,
    required NextPrayer? nextPrayer,
    required bool useTurkish,
    required AppStrings strings,
    String appTheme = 'midnight',
    String appAccent = 'gold',
    String widgetStyle = 'theme',
    bool showHeader = true,
    String textSize = 'standard',
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await initializeDateFormatting(strings.code);
      await _channel.invokeMethod(
        'updateWidgets',
        widgetPayload(
          schedule: schedule,
          nextPrayer: nextPrayer,
          useTurkish: useTurkish,
          strings: strings,
          now: DateTime.now(),
          appTheme: appTheme,
          appAccent: appAccent,
          widgetStyle: widgetStyle,
          showHeader: showHeader,
          textSize: textSize,
        ),
      );
    } catch (_) {
      // Non-fatal if platform channel is unhandled or in tests
    }
  }
}

Map<String, Object?> widgetPayload({
  required PrayerSchedule schedule,
  required NextPrayer? nextPrayer,
  required bool useTurkish,
  required AppStrings strings,
  required DateTime now,
  String appTheme = 'midnight',
  String appAccent = 'gold',
  String widgetStyle = 'theme',
  bool showHeader = true,
  String textSize = 'standard',
}) {
  final items = schedule.items;
  String label(PrayerItem i) =>
      '${i.type.displayName(useTurkish: useTurkish)} ${i.time}';

  var previous = '';
  var following = '';
  var progress = 0;
  final next = nextPrayer?.item;
  final index =
      next == null ? -1 : items.indexWhere((i) => i.type == next.type);
  if (next != null && index >= 0 && items.isNotEmpty) {
    final afterToday = next.dateTime.isAfter(items.last.dateTime);
    final prevItem = afterToday || index == 0 ? items.last : items[index - 1];
    final prevTime = afterToday || index > 0
        ? prevItem.dateTime
        : prevItem.dateTime.subtract(const Duration(days: 1));
    previous = label(prevItem);
    if (!afterToday && index + 1 < items.length)
      following = label(items[index + 1]);
    final span = next.dateTime.difference(prevTime).inSeconds;
    if (span > 0) {
      progress =
          (now.difference(prevTime).inSeconds * 100 ~/ span).clamp(0, 100);
    }
  }

  final hijriWords = schedule.hijriDate
      .split(' ')
      .where(
          (w) => w.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(w) && w != 'AH')
      .join(' ');

  return {
    'city': schedule.city,
    'appTheme': appTheme,
    'appAccent': appAccent,
    'widgetStyle': widgetStyle,
    'showHeader': showHeader,
    'textSize': textSize,
    'hijriShort': hijriWords,
    'dateShort':
        DateFormat('d MMM', strings.code).format(schedule.effectiveDate),
    'todayLabel': strings.todaysPrayers,
    'nextLabel': nextPrayer?.isTomorrowFajr == true
        ? strings.tomorrowFajr
        : strings.nextPrayer,
    'nextName': next?.type.displayName(useTurkish: useTurkish) ?? '',
    'nextArabic': next?.type.arabicName ?? '',
    'nextTime': next?.time ?? '',
    'nextRemaining': nextPrayer == null
        ? ''
        : strings.inDuration(nextPrayer.formatRemaining(strings)),
    'progress': progress,
    'previousPrayer': previous,
    'followingPrayer': following,
    'prayers': [
      for (final item in items)
        {
          'name': item.type.displayName(useTurkish: useTurkish),
          'arabic': item.type.arabicName,
          'time': item.time,
          'isNext': next?.type == item.type,
        },
    ],
  };
}
