import '../l10n/app_strings.dart';
import 'calculation_method.dart';
import 'prayer_type.dart';

class PrayerItem {
  final PrayerType type;
  final String time; // "HH:mm"
  final DateTime dateTime;

  const PrayerItem({
    required this.type,
    required this.time,
    required this.dateTime,
  });

  PrayerItem withOffset(int minutes) {
    if (minutes == 0) return this;
    final shifted = dateTime.add(Duration(minutes: minutes));
    final formatted =
        '${shifted.hour.toString().padLeft(2, '0')}:${shifted.minute.toString().padLeft(2, '0')}';
    return PrayerItem(type: type, time: formatted, dateTime: shifted);
  }

  Map<String, dynamic> toJson() => {
        'type': type.englishName,
        'time': time,
        'timestamp': dateTime.millisecondsSinceEpoch,
      };

  factory PrayerItem.fromJson(Map<String, dynamic> json) {
    return PrayerItem(
      type: PrayerType.fromKey(json['type'] as String),
      time: json['time'] as String,
      dateTime: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int),
    );
  }
}

class NextPrayer {
  final PrayerItem item;
  final Duration remaining;
  final bool isTomorrowFajr;

  const NextPrayer({
    required this.item,
    required this.remaining,
    this.isTomorrowFajr = false,
  });

  String formatRemaining([AppStrings? strings]) {
    final hours = remaining.inHours;
    final mins = remaining.inMinutes % 60;
    final secs = remaining.inSeconds % 60;

    final h = strings?.hourUnit ?? 'h';
    final m = strings?.minUnit ?? 'm';
    final s = strings?.secUnit ?? 's';

    if (hours > 0) {
      return '$hours$h $mins$m';
    } else if (mins > 0) {
      return '$mins$m $secs$s';
    } else {
      return '$secs$s';
    }
  }

  String get formattedRemaining => formatRemaining();
}

class PrayerSchedule {
  final String city;
  final String country;
  final CalculationMethod method;
  final String hijriDate;
  final String gregorianDate;
  final List<PrayerItem> items;
  final DateTime? date;

  const PrayerSchedule({
    required this.city,
    required this.country,
    required this.method,
    required this.hijriDate,
    required this.gregorianDate,
    required this.items,
    this.date,
  });

  DateTime get effectiveDate {
    if (date != null) return date!;
    if (items.isNotEmpty) return items.first.dateTime;
    return DateTime.now();
  }

  PrayerSchedule withOffsets(Map<PrayerType, int> offsets) {
    if (offsets.values.every((v) => v == 0)) return this;
    return PrayerSchedule(
      city: city,
      country: country,
      method: method,
      hijriDate: hijriDate,
      gregorianDate: gregorianDate,
      date: date,
      items: [
        for (final item in items) item.withOffset(offsets[item.type] ?? 0),
      ],
    );
  }

  bool isSameDay(DateTime other) {
    final d = effectiveDate;
    return d.year == other.year && d.month == other.month && d.day == other.day;
  }

  NextPrayer? nextPrayer([DateTime? currentTime]) {
    final now = currentTime ?? DateTime.now();
    if (items.isEmpty) return null;

    for (final item in items) {
      if (item.dateTime.isAfter(now)) {
        return NextPrayer(
          item: item,
          remaining: item.dateTime.difference(now),
        );
      }
    }

    // Past Isha -> Next is tomorrow's Fajr
    final fajr = items.firstWhere(
      (i) => i.type == PrayerType.fajr,
      orElse: () => items.first,
    );

    final tomorrowFajrDate = DateTime(
      fajr.dateTime.year,
      fajr.dateTime.month,
      fajr.dateTime.day + 1,
      fajr.dateTime.hour,
      fajr.dateTime.minute,
      fajr.dateTime.second,
    );
    final tomorrowFajrItem = PrayerItem(
      type: PrayerType.fajr,
      time: fajr.time,
      dateTime: tomorrowFajrDate,
    );

    return NextPrayer(
      item: tomorrowFajrItem,
      remaining: tomorrowFajrDate.difference(now),
      isTomorrowFajr: true,
    );
  }

  Map<String, dynamic> toJson() => {
        'city': city,
        'country': country,
        'method': method.id,
        'hijriDate': hijriDate,
        'gregorianDate': gregorianDate,
        'date': (date ?? (items.isNotEmpty ? items.first.dateTime : null))
            ?.millisecondsSinceEpoch,
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory PrayerSchedule.fromJson(Map<String, dynamic> json) {
    return PrayerSchedule(
      city: json['city'] as String,
      country: json['country'] as String,
      method: CalculationMethod.fromId(json['method'] as int?),
      hijriDate: json['hijriDate'] as String,
      gregorianDate: json['gregorianDate'] as String,
      date: json['date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['date'] as int)
          : null,
      items: (json['items'] as List<dynamic>)
          .map((i) => PrayerItem.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }
}
