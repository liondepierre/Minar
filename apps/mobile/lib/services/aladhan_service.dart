import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/calculation_method.dart';
import '../models/prayer_schedule.dart';
import '../models/prayer_type.dart';
import '../models/weekly_schedule.dart';

class AlAdhanService {
  static const String _baseUrl = 'https://api.aladhan.com/v1';

  static Map<String, String> buildQueryParams({
    required CalculationMethod method,
    AsrMadhhab asrMadhhab = AsrMadhhab.standard,
    HighLatitudeRule highLatitudeRule = HighLatitudeRule.auto,
    Map<String, String> extra = const {},
  }) {
    return {
      ...extra,
      'method': method.id.toString(),
      'school': asrMadhhab.school.toString(),
      if (highLatitudeRule != HighLatitudeRule.auto)
        'latitudeAdjustmentMethod': highLatitudeRule.id.toString(),
    };
  }

  DateTime _parseTime(String timeStr, DateTime targetDate) {
    final cleanTime = timeStr.split(' ').first;
    final parts = cleanTime.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    return DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      hour,
      minute,
    );
  }

  List<PrayerItem> _parsePrayerItems(
    Map<String, dynamic> timings,
    DateTime targetDate,
  ) {
    return [
      PrayerItem(
        type: PrayerType.fajr,
        time: (timings['Fajr'] as String).split(' ').first,
        dateTime: _parseTime(timings['Fajr'] as String, targetDate),
      ),
      PrayerItem(
        type: PrayerType.sunrise,
        time: (timings['Sunrise'] as String).split(' ').first,
        dateTime: _parseTime(timings['Sunrise'] as String, targetDate),
      ),
      PrayerItem(
        type: PrayerType.dhuhr,
        time: (timings['Dhuhr'] as String).split(' ').first,
        dateTime: _parseTime(timings['Dhuhr'] as String, targetDate),
      ),
      PrayerItem(
        type: PrayerType.asr,
        time: (timings['Asr'] as String).split(' ').first,
        dateTime: _parseTime(timings['Asr'] as String, targetDate),
      ),
      PrayerItem(
        type: PrayerType.maghrib,
        time: (timings['Maghrib'] as String).split(' ').first,
        dateTime: _parseTime(timings['Maghrib'] as String, targetDate),
      ),
      PrayerItem(
        type: PrayerType.isha,
        time: (timings['Isha'] as String).split(' ').first,
        dateTime: _parseTime(timings['Isha'] as String, targetDate),
      ),
    ];
  }

  PrayerSchedule _parseAlAdhanResponse(
    Map<String, dynamic> data, {
    required String city,
    required String country,
    required CalculationMethod method,
    required DateTime targetDate,
  }) {
    final timings = data['timings'] as Map<String, dynamic>;
    final dateObj = data['date'] as Map<String, dynamic>;
    final hijri = dateObj['hijri'] as Map<String, dynamic>?;

    String hijriFormatted = '';
    if (hijri != null) {
      final day = hijri['day'] ?? '';
      final month = (hijri['month'] as Map<String, dynamic>?)?['en'] ?? '';
      final year = hijri['year'] ?? '';
      hijriFormatted = '$day $month $year AH';
    }

    return PrayerSchedule(
      city: city,
      country: country,
      method: method,
      hijriDate: hijriFormatted,
      gregorianDate:
          '${targetDate.day.toString().padLeft(2, '0')}.${targetDate.month.toString().padLeft(2, '0')}.${targetDate.year}',
      date: targetDate,
      items: _parsePrayerItems(timings, targetDate),
    );
  }

  Future<WeeklySchedule?> fetchWeeklyTimingsByCoordinates({
    required double latitude,
    required double longitude,
    required String city,
    required String country,
    required CalculationMethod method,
    AsrMadhhab asrMadhhab = AsrMadhhab.standard,
    HighLatitudeRule highLatitudeRule = HighLatitudeRule.auto,
  }) async {
    try {
      final now = DateTime.now();
      final queryParams = buildQueryParams(
        method: method,
        asrMadhhab: asrMadhhab,
        highLatitudeRule: highLatitudeRule,
        extra: {
          'latitude': latitude.toStringAsFixed(5),
          'longitude': longitude.toStringAsFixed(5),
        },
      );
      final uri = Uri.parse('$_baseUrl/calendar/${now.year}/${now.month}')
          .replace(queryParameters: queryParams);

      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>?;
      if (data == null || data.isEmpty) return null;

      final todayDay = now.day;
      final days = <PrayerSchedule>[];

      for (int i = 0; i < data.length; i++) {
        final dayData = data[i] as Map<String, dynamic>;
        final dateObj = dayData['date'] as Map<String, dynamic>?;
        final gregorianObj = dateObj?['gregorian'] as Map<String, dynamic>?;
        final dNum = int.tryParse(gregorianObj?['day']?.toString() ?? '');

        if (dNum != null && dNum >= todayDay && days.length < 31) {
          final target = DateTime(now.year, now.month, dNum);
          days.add(_parseAlAdhanResponse(
            dayData,
            city: city,
            country: country,
            method: method,
            targetDate: target,
          ));
        }
      }

      // If near end of month, fetch next month's start so we always have a full week
      if (days.length < 8) {
        try {
          final nextMonthDate = DateTime(now.year, now.month + 1, 1);
          final nextUri = Uri.parse(
                  '$_baseUrl/calendar/${nextMonthDate.year}/${nextMonthDate.month}')
              .replace(queryParameters: queryParams);
          final nextRes =
              await http.get(nextUri).timeout(const Duration(seconds: 5));
          if (nextRes.statusCode == 200) {
            final nextJson = jsonDecode(nextRes.body) as Map<String, dynamic>;
            final nextData = nextJson['data'] as List<dynamic>?;
            if (nextData != null) {
              for (int i = 0; i < nextData.length && days.length < 8; i++) {
                final dayData = nextData[i] as Map<String, dynamic>;
                final dateObj = dayData['date'] as Map<String, dynamic>?;
                final gregorianObj =
                    dateObj?['gregorian'] as Map<String, dynamic>?;
                final dNum =
                    int.tryParse(gregorianObj?['day']?.toString() ?? '');
                if (dNum != null) {
                  final target =
                      DateTime(nextMonthDate.year, nextMonthDate.month, dNum);
                  days.add(_parseAlAdhanResponse(
                    dayData,
                    city: city,
                    country: country,
                    method: method,
                    targetDate: target,
                  ));
                }
              }
            }
          }
        } catch (_) {}
      }

      if (days.isEmpty) return null;

      return WeeklySchedule(
        city: city,
        country: country,
        method: method,
        days: days,
      );
    } catch (_) {
      return null;
    }
  }

  Future<WeeklySchedule?> fetchWeeklyTimings({
    required String city,
    required String country,
    required CalculationMethod method,
    AsrMadhhab asrMadhhab = AsrMadhhab.standard,
    HighLatitudeRule highLatitudeRule = HighLatitudeRule.auto,
  }) async {
    try {
      final now = DateTime.now();
      final queryParams = buildQueryParams(
        method: method,
        asrMadhhab: asrMadhhab,
        highLatitudeRule: highLatitudeRule,
        extra: {
          'city': city.trim(),
          'country': country.trim(),
        },
      );
      final uri = Uri.parse('$_baseUrl/calendarByCity/${now.year}/${now.month}')
          .replace(queryParameters: queryParams);

      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>?;
      if (data == null || data.isEmpty) return null;

      final todayDay = now.day;
      final days = <PrayerSchedule>[];

      for (int i = 0; i < data.length; i++) {
        final dayData = data[i] as Map<String, dynamic>;
        final dateObj = dayData['date'] as Map<String, dynamic>?;
        final gregorianObj = dateObj?['gregorian'] as Map<String, dynamic>?;
        final dNum = int.tryParse(gregorianObj?['day']?.toString() ?? '');

        if (dNum != null && dNum >= todayDay && days.length < 31) {
          final target = DateTime(now.year, now.month, dNum);
          days.add(_parseAlAdhanResponse(
            dayData,
            city: city,
            country: country,
            method: method,
            targetDate: target,
          ));
        }
      }

      // If near end of month, fetch next month's start so we always have a full week
      if (days.length < 8) {
        try {
          final nextMonthDate = DateTime(now.year, now.month + 1, 1);
          final nextUri = Uri.parse(
                  '$_baseUrl/calendarByCity/${nextMonthDate.year}/${nextMonthDate.month}')
              .replace(queryParameters: queryParams);
          final nextRes =
              await http.get(nextUri).timeout(const Duration(seconds: 5));
          if (nextRes.statusCode == 200) {
            final nextJson = jsonDecode(nextRes.body) as Map<String, dynamic>;
            final nextData = nextJson['data'] as List<dynamic>?;
            if (nextData != null) {
              for (int i = 0; i < nextData.length && days.length < 8; i++) {
                final dayData = nextData[i] as Map<String, dynamic>;
                final dateObj = dayData['date'] as Map<String, dynamic>?;
                final gregorianObj =
                    dateObj?['gregorian'] as Map<String, dynamic>?;
                final dNum =
                    int.tryParse(gregorianObj?['day']?.toString() ?? '');
                if (dNum != null) {
                  final target =
                      DateTime(nextMonthDate.year, nextMonthDate.month, dNum);
                  days.add(_parseAlAdhanResponse(
                    dayData,
                    city: city,
                    country: country,
                    method: method,
                    targetDate: target,
                  ));
                }
              }
            }
          }
        } catch (_) {}
      }

      if (days.isEmpty) return null;

      return WeeklySchedule(
        city: city,
        country: country,
        method: method,
        days: days,
      );
    } catch (_) {
      return null;
    }
  }

  Future<PrayerSchedule?> fetchTimingsByCoordinates({
    required double latitude,
    required double longitude,
    required String city,
    required String country,
    required CalculationMethod method,
    AsrMadhhab asrMadhhab = AsrMadhhab.standard,
    HighLatitudeRule highLatitudeRule = HighLatitudeRule.auto,
    DateTime? forDate,
  }) async {
    final weekly = await fetchWeeklyTimingsByCoordinates(
      latitude: latitude,
      longitude: longitude,
      city: city,
      country: country,
      method: method,
      asrMadhhab: asrMadhhab,
      highLatitudeRule: highLatitudeRule,
    );
    if (weekly != null) return weekly.effectiveSchedule();

    // Fallback single-day call
    try {
      final date = forDate ?? DateTime.now();
      final dd = date.day.toString().padLeft(2, '0');
      final mm = date.month.toString().padLeft(2, '0');
      final dateSeg = '$dd-$mm-${date.year}';

      final uri = Uri.parse('$_baseUrl/timings/$dateSeg').replace(
        queryParameters: buildQueryParams(
          method: method,
          asrMadhhab: asrMadhhab,
          highLatitudeRule: highLatitudeRule,
          extra: {
            'latitude': latitude.toStringAsFixed(5),
            'longitude': longitude.toStringAsFixed(5),
          },
        ),
      );

      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null) return null;

      return _parseAlAdhanResponse(
        data,
        city: city,
        country: country,
        method: method,
        targetDate: date,
      );
    } catch (_) {
      return null;
    }
  }

  Future<PrayerSchedule?> fetchTimings({
    required String city,
    required String country,
    required CalculationMethod method,
    AsrMadhhab asrMadhhab = AsrMadhhab.standard,
    HighLatitudeRule highLatitudeRule = HighLatitudeRule.auto,
  }) async {
    final weekly = await fetchWeeklyTimings(
      city: city,
      country: country,
      method: method,
      asrMadhhab: asrMadhhab,
      highLatitudeRule: highLatitudeRule,
    );
    if (weekly != null) return weekly.effectiveSchedule();

    try {
      final uri = Uri.parse('$_baseUrl/timingsByCity').replace(
        queryParameters: buildQueryParams(
          method: method,
          asrMadhhab: asrMadhhab,
          highLatitudeRule: highLatitudeRule,
          extra: {
            'city': city.trim(),
            'country': country.trim(),
          },
        ),
      );

      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null) return null;

      return _parseAlAdhanResponse(
        data,
        city: city,
        country: country,
        method: method,
        targetDate: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}
