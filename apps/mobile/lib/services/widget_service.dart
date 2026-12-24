import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../l10n/app_strings.dart';
import '../models/prayer_schedule.dart';

class WidgetService {
  static Future<void> _pendingUpdate = Future.value();

  static const _widgets = [
    'HeroWidgetReceiver',
    'TimelineWidgetReceiver',
    'DashboardWidgetReceiver',
    'ArcWidgetReceiver',
    'PillWidgetReceiver',
  ];

  static Future<void> updateWidgets({
    required PrayerSchedule schedule,
    required NextPrayer? nextPrayer,
    required bool useTurkish,
    required AppStrings strings,
    String appTheme = 'midnight',
    String appAccent = 'gold',
    String widgetStyle = 'theme',
    String widgetAccent = 'gold',
    bool showHeader = true,
    String textSize = 'standard',
    String widgetFont = 'sans',
    bool showDualLabels = false,
    bool showArabic = true,
    bool showHijri = true,
    List<PrayerSchedule>? days,
  }) async {
    if (!Platform.isAndroid) return;
    final previous = _pendingUpdate;
    final complete = Completer<void>();
    _pendingUpdate = complete.future;
    try {
      await previous;
      await initializeDateFormatting(strings.code);
      final schedules = days?.isNotEmpty == true ? days! : [schedule];
      final payload = widgetPayload(
        schedule: schedule,
        nextPrayer: nextPrayer,
        useTurkish: useTurkish,
        strings: strings,
        now: DateTime.now(),
        appTheme: appTheme,
        appAccent: appAccent,
        widgetStyle: widgetStyle,
        widgetAccent: widgetAccent,
        showHeader: showHeader,
        textSize: textSize,
        widgetFont: widgetFont,
        showDualLabels: showDualLabels,
        showArabic: showArabic,
        showHijri: showHijri,
        days: schedules,
      );
      final saved = await HomeWidget.saveWidgetData<String>(
          'minar_widget_data', jsonEncode(payload));
      if (saved != true) {
        throw PlatformException(
            code: 'widget_save_failed', message: 'Failed to save widget data');
      }
      final now = DateTime.now();
      final updates = <DateTime>[];
      for (final day in schedules) {
        updates.add(DateTime(day.effectiveDate.year, day.effectiveDate.month,
            day.effectiveDate.day));
        updates.addAll(day.items.map((item) => item.dateTime));
      }
      final futureUpdates = updates.where((time) => time.isAfter(now)).toList();
      for (final widget in _widgets) {
        await HomeWidget.updateWidget(androidName: widget);
        await HomeWidget.scheduleWidgetUpdates(futureUpdates,
            androidName: widget);
      }
    } on PlatformException catch (error, stack) {
      debugPrint('Failed to update home screen widgets: $error\n$stack');
    } finally {
      complete.complete();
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
  String widgetAccent = 'gold',
  bool showHeader = true,
  String textSize = 'standard',
  String widgetFont = 'sans',
  bool showDualLabels = false,
  bool showArabic = true,
  bool showHijri = true,
  List<PrayerSchedule>? days,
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
    if (!afterToday && index + 1 < items.length) {
      following = label(items[index + 1]);
    }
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

  final allItems = [
    for (final day in days?.isNotEmpty == true ? days! : [schedule])
      ...day.items,
  ]..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  Map<String, Object> prayerData(PrayerItem item) {
    final position = allItems.indexOf(item);
    final previous = position > 0 ? allItems[position - 1] : null;
    final span = previous == null
        ? 0
        : item.dateTime.difference(previous.dateTime).inSeconds;
    final progress = span > 0
        ? (now.difference(previous!.dateTime).inSeconds * 100 ~/ span)
            .clamp(0, 100)
        : 0;
    final remaining = item.dateTime.difference(now);
    return {
      'id': item.type.name,
      'tr': item.type.turkishName,
      'en': item.type.englishName,
      'ar': item.type.arabicName,
      'time': item.time,
      'timestamp': item.dateTime.millisecondsSinceEpoch,
      'remaining': remaining.isNegative
          ? ''
          : strings.inDuration(NextPrayer(item: item, remaining: remaining)
              .formatRemaining(strings)),
      'progressPct': progress,
    };
  }

  return {
    'location': [schedule.city, schedule.country]
        .where((part) => part.trim().isNotEmpty)
        .join(', '),
    'gregorianDate': schedule.gregorianDate,
    'hijriDate': schedule.hijriDate,
    'method': schedule.method.title,
    'afterLabel': strings.widgetAfter,
    'refreshLabel': strings.widgetRefresh,
    'prefs': {
      'theme': widgetStyle == 'transparent'
          ? 'transparent'
          : widgetStyle == 'glass'
              ? 'glass'
              : widgetStyle == 'amoled' ||
                      (widgetStyle == 'theme' && appTheme == 'amoled')
                  ? 'amoled'
                  : const {
                      'emerald',
                      'royal',
                      'burgundy',
                      'slate',
                      'teal',
                      'pixel'
                    }.contains(widgetStyle)
                      ? widgetStyle
                      : 'navy',
      'accent': widgetAccent,
      'showDualLabels': showDualLabels,
      'showArabic': showArabic,
      'showHijri': showHijri,
      'showHeader': showHeader,
      'textSize': textSize,
      'font': widgetFont,
      'useTurkish': useTurkish,
    },
    'days': [
      for (final day in days ?? [schedule])
        {
          'date': DateTime(day.effectiveDate.year, day.effectiveDate.month,
                  day.effectiveDate.day)
              .millisecondsSinceEpoch,
          'gregorianDate': day.gregorianDate,
          'hijriDate': day.hijriDate,
          'prayers': [
            for (final item in day.items) prayerData(item),
          ],
        },
    ],
    'city': schedule.city,
    'appTheme': appTheme,
    'appAccent': appAccent,
    'widgetStyle': widgetStyle,
    'showHeader': showHeader,
    'textSize': textSize,
    'widgetFont': widgetFont,
    'hijriShort': hijriWords,
    'dateShort':
        DateFormat('d MMM', strings.code).format(schedule.effectiveDate),
    'todayLabel': strings.todaysPrayers,
    'nextLabel': strings.nextPrayer,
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
          ...prayerData(item),
          'name': item.type.displayName(useTurkish: useTurkish),
          'arabic': item.type.arabicName,
          'isNext': next?.type == item.type,
        },
    ],
  };
}
