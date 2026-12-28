import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/calculation_method.dart';
import '../models/prayer_schedule.dart';
import '../models/prayer_type.dart';
import '../models/weekly_schedule.dart';
import 'geocoding_service.dart';

class DiyanetDistrict {
  final String id;
  final String name;

  const DiyanetDistrict({required this.id, required this.name});
}

class DiyanetService {
  static const String _baseUrl = 'https://ezanvakti.imsakiyem.com/api';

  static final RegExp _parenRegionRegex = RegExp(r'\(([^)]+)\)');
  static final RegExp _tokenSplitRegex = RegExp(r'[\s\-_,]+');
  static const Set<String> _stopWords = {
    'kommune',
    'municipality',
    'county',
    'district',
    'city',
    'town',
    'province',
    'region',
    'shahr',
    'sehir',
    'ili',
    'ilcesi',
  };

  static const Map<String, List<String>> _cityQueryAliases = {
    'copenhagen': ['kopenhag'],
    'kobenhavn': ['kopenhag'],
    'kopenhagen': ['kopenhag'],
    'munich': ['munih'],
    'munchen': ['munih'],
    'cologne': ['koln'],
    'vienna': ['viyana'],
    'brussels': ['bruksel'],
    'geneva': ['cenevre'],
    'zurich': ['zurih'],
    'rome': ['roma'],
    'milan': ['milano'],
    'naples': ['napoli'],
    'venice': ['venedik'],
    'athens': ['atina'],
    'prague': ['prag'],
    'warsaw': ['varsova'],
    'lisbon': ['lizbon'],
    'moscow': ['moskova'],
    'the hague': ['lahey'],
    'den haag': ['lahey'],
    'gothenburg': ['goteborg'],
    'cairo': ['kahire'],
    'algiers': ['cezayir'],
    'tunis': ['tunus'],
    'mecca': ['mekke'],
    'makkah': ['mekke'],
    'medina': ['medine'],
    'jerusalem': ['kudus'],
    'damascus': ['sam'],
    'beirut': ['beyrut'],
    'baghdad': ['bagdat'],
    'bucharest': ['bukres'],
    'sofia': ['sofya'],
    'belgrade': ['belgrad'],
    'sarajevo': ['saraybosna'],
    'skopje': ['uskup'],
    'nicosia': ['lefkosa'],
  };

  /// District IDs cached by normalized "city|country|region" to avoid cross-country/region collisions.
  final Map<String, String> _districtCache = {};

  /// Country ID -> normalized Turkish/English name from `/locations/countries`.
  Map<String, String>? _countryNameById;

  /// Country ID -> (state ID -> name) from `/locations/states?countryId=...`.
  final Map<String, Map<String, String>> _stateNamesByCountry = {};

  static String _cacheKey(String city, String? country, [String? region]) {
    return '${GeocodingService.normalize(city)}|${GeocodingService.normalize(country ?? '')}|${GeocodingService.normalize(region ?? '')}';
  }

  String? cachedDistrictId(
    String city, {
    String? country,
    String? region,
  }) {
    final keyWithRegion = _cacheKey(city, country, region);
    return _districtCache[keyWithRegion] ?? _districtCache[_cacheKey(city, country)];
  }

  static String? _extractString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is Map<String, dynamic>) {
        final nested = value['name_en'] ?? value['name'];
        if (nested is String && nested.trim().isNotEmpty) return nested.trim();
      }
    }
    return null;
  }

  static String? _extractId(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is num) return value.toString();
    if (value is Map<String, dynamic>) {
      final id = value['_id'];
      if (id is String && id.trim().isNotEmpty) return id.trim();
    }
    return null;
  }

  static String? _extractItemCountry(Map<String, dynamic> item) {
    final direct = _extractString(item, [
      'country_name_en',
      'country_name',
      'country_en',
      'country',
    ]);
    if (direct != null) return direct;
    final state = item['state'];
    if (state is Map<String, dynamic>) {
      return _extractString(state, [
        'country_name_en',
        'country_name',
        'country_en',
        'country',
      ]);
    }
    return null;
  }

  static String? _extractItemRegion(Map<String, dynamic> item, String rawName) {
    final direct = _extractString(item, [
      'state_name_en',
      'state_name',
      'state_en',
      'state',
      'region',
      'city_name',
      'city',
    ]);
    if (direct != null) return direct;
    final match = _parenRegionRegex.firstMatch(rawName);
    return match?.group(1)?.trim();
  }

  Future<Map<String, String>?> _loadCountries(http.Client? client) async {
    if (_countryNameById != null) return _countryNameById;
    try {
      final uri = Uri.parse('$_baseUrl/locations/countries');
      final future = client != null ? client.get(uri) : http.get(uri);
      final res = await future.timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>?;
      if (data == null || data.isEmpty) return null;
      final map = <String, String>{};
      for (final raw in data) {
        if (raw is! Map<String, dynamic>) continue;
        final id = _extractId(raw, '_id');
        final name = (raw['name_en'] ?? raw['name']) as String?;
        if (id != null && name != null && name.trim().isNotEmpty) {
          map[id] = name.trim();
        }
      }
      if (map.isNotEmpty) _countryNameById = map;
      return map.isNotEmpty ? map : null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, String>?> _loadStates(
    String countryId,
    http.Client? client,
  ) async {
    final cached = _stateNamesByCountry[countryId];
    if (cached != null) return cached;
    try {
      final uri = Uri.parse('$_baseUrl/locations/states')
          .replace(queryParameters: {'countryId': countryId});
      final future = client != null ? client.get(uri) : http.get(uri);
      final res = await future.timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as List<dynamic>?;
      if (data == null || data.isEmpty) return null;
      final map = <String, String>{};
      for (final raw in data) {
        if (raw is! Map<String, dynamic>) continue;
        final id = _extractId(raw, '_id');
        final name = (raw['name_en'] ?? raw['name']) as String?;
        if (id != null && name != null && name.trim().isNotEmpty) {
          map[id] = name.trim();
        }
      }
      if (map.isNotEmpty) _stateNamesByCountry[countryId] = map;
      return map.isNotEmpty ? map : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _resolveItemCountry(
    Map<String, dynamic> item,
    http.Client? client,
  ) async {
    final inline = _extractItemCountry(item);
    if (inline != null) return inline;
    final countryId = _extractId(item, 'country_id');
    if (countryId == null) return null;
    final countries = await _loadCountries(client);
    return countries?[countryId];
  }

  Future<String?> _resolveItemRegion(
    Map<String, dynamic> item,
    String rawName,
    http.Client? client,
  ) async {
    final inline = _extractItemRegion(item, rawName);
    if (inline != null) return inline;
    final stateId = _extractId(item, 'state_id');
    final countryId = _extractId(item, 'country_id');
    if (stateId == null || countryId == null) return null;
    final states = await _loadStates(countryId, client);
    return states?[stateId];
  }

  static bool _matchesCandidateName(
    Map<String, dynamic> raw,
    Set<String> targetNames,
  ) {
    final rawTr = raw['name'] as String?;
    final rawEn = raw['name_en'] as String?;
    for (final candidate in [rawTr, rawEn]) {
      if (candidate == null || candidate.trim().isEmpty) continue;
      final stripped = candidate.split('(').first.trim();
      if (targetNames.contains(GeocodingService.normalize(stripped)) ||
          targetNames.contains(GeocodingService.normalize(candidate))) {
        return true;
      }
    }
    return false;
  }

  DateTime _parseTime(String timeStr, DateTime targetDate) {
    final parts = timeStr.split(':');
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

  Future<DiyanetDistrict?> searchDistrict(
    String cityQuery, {
    String? expectedCountry,
    String? expectedRegion,
    http.Client? client,
  }) async {
    try {
      final cleanQuery = GeocodingService.sanitize(cityQuery);
      if (!GeocodingService.isValidPlaceName(cleanQuery)) return null;

      final cleanCountry = expectedCountry != null
          ? GeocodingService.sanitize(expectedCountry)
          : '';
      final strictCountryMode = cleanCountry.isNotEmpty;
      final normQuery = GeocodingService.normalize(cleanQuery);
      final cacheKey = _cacheKey(
        cleanQuery,
        strictCountryMode ? cleanCountry : null,
        expectedRegion,
      );
      if (_districtCache.containsKey(cacheKey)) {
        final id = _districtCache[cacheKey]!;
        return DiyanetDistrict(id: id, name: cleanQuery.toUpperCase());
      }

      // Extract search terms: remove common administrative noise words
      final tokens = normQuery
          .split(_tokenSplitRegex)
          .where((t) => t.isNotEmpty && !_stopWords.contains(t))
          .toList();

      final searchWords = tokens.isNotEmpty ? tokens : [normQuery];
      final aliases = _cityQueryAliases[normQuery] ??
          _cityQueryAliases[searchWords.first] ??
          const <String>[];

      // Try specific word first, full query, then Turkish city aliases (e.g. "kopenhag")
      final queriesToTry = <String>[
        searchWords.first,
        if (searchWords.length > 1) normQuery,
        ...aliases,
      ];

      final normExpectedRegion = expectedRegion != null
          ? GeocodingService.normalize(expectedRegion)
          : '';

      for (final q in queriesToTry) {
        final uri = Uri.parse('$_baseUrl/locations/search/districts')
            .replace(queryParameters: {'q': q.toLowerCase()});

        final future = client != null ? client.get(uri) : http.get(uri);
        final res = await future.timeout(const Duration(seconds: 8));
        if (res.statusCode != 200) continue;

        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final data = json['data'] as List<dynamic>?;
        if (data == null || data.isEmpty) continue;

        final targetNames = <String>{normQuery, q, ...aliases};

        // 1. Exact match pass (collecting all candidates to detect ambiguity)
        final exactMatches = <Map<String, dynamic>>[];
        for (final raw in data) {
          if (raw is! Map<String, dynamic>) continue;
          if (!_matchesCandidateName(raw, targetNames)) continue;

          if (strictCountryMode) {
            final itemCountry = await _resolveItemCountry(raw, client);
            if (itemCountry == null ||
                !GeocodingService.countriesMatch(itemCountry, cleanCountry)) {
              continue;
            }
          }
          exactMatches.add(raw);
        }

        if (exactMatches.length == 1) {
          final item = exactMatches.first;
          final id = item['_id'] as String;
          _districtCache[cacheKey] = id;
          return DiyanetDistrict(
            id: id,
            name: (item['name'] as String).toUpperCase(),
          );
        }

        if (exactMatches.length > 1) {
          if (normExpectedRegion.isNotEmpty) {
            final regionMatches = <Map<String, dynamic>>[];
            for (final item in exactMatches) {
              final rawName =
                  (item['name_en'] ?? item['name']) as String? ?? '';
              final region = await _resolveItemRegion(item, rawName, client);
              if (region == null) continue;
              final normRegion = GeocodingService.normalize(region);
              if (normRegion == normExpectedRegion ||
                  normRegion.contains(normExpectedRegion) ||
                  normExpectedRegion.contains(normRegion)) {
                regionMatches.add(item);
              }
            }
            if (regionMatches.length == 1) {
              final item = regionMatches.first;
              final id = item['_id'] as String;
              _districtCache[cacheKey] = id;
              return DiyanetDistrict(
                id: id,
                name: (item['name'] as String).toUpperCase(),
              );
            }
          }
          // Ambiguous match — never guess a district ID.
          return null;
        }

        // In strict country mode, never fall back to loose substring matching.
        if (strictCountryMode) continue;

        // 2. Unverified legacy token match pass (only when no country is supplied)
        final tokenMatches = <Map<String, dynamic>>[];
        for (final raw in data) {
          if (raw is! Map<String, dynamic>) continue;
          final rawName = (raw['name_en'] ?? raw['name']) as String?;
          if (rawName == null) continue;

          final strippedName = rawName.split('(').first.trim();
          final normName = GeocodingService.normalize(strippedName);

          if (searchWords.contains(normName) ||
              normQuery.contains(normName) ||
              normName.contains(normQuery)) {
            tokenMatches.add(raw);
          }
        }
        if (tokenMatches.length == 1) {
          final item = tokenMatches.first;
          final id = item['_id'] as String;
          _districtCache[cacheKey] = id;
          return DiyanetDistrict(
            id: id,
            name: (item['name'] as String).toUpperCase(),
          );
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Fetches rolling schedules covering today + 7 future days.
  /// Combines monthly and weekly endpoints to guarantee local today is always
  /// included regardless of timezone differences with Turkey (UTC+3).
  Future<WeeklySchedule?> fetchWeeklyTimings({
    required String city,
    required String country,
    String? region,
    String? districtId,
    bool allowDistrictLookup = true,
    http.Client? client,
  }) async {
    try {
      final cacheKey = _cacheKey(city, country, region);
      String? targetId = districtId;
      if (targetId == null || targetId.isEmpty) {
        if (!allowDistrictLookup) return null;
        targetId = _districtCache[cacheKey] ??
            _districtCache[_cacheKey(city, country)];
      }

      if (targetId == null || targetId.isEmpty) {
        final district = await searchDistrict(
          city,
          expectedCountry: country,
          expectedRegion: region,
          client: client,
        );
        if (district == null) return null;
        targetId = district.id;
      }

      _districtCache[cacheKey] = targetId;
      _districtCache[_cacheKey(city, country)] = targetId;

      final uriMonthly = Uri.parse('$_baseUrl/prayer-times/$targetId/monthly');
      final uriWeekly = Uri.parse('$_baseUrl/prayer-times/$targetId/weekly');

      final getFn = client != null ? client.get : http.get;
      Future<http.Response?> safeGet(Uri uri) async {
        try {
          return await getFn(uri).timeout(const Duration(seconds: 8));
        } catch (_) {
          return null;
        }
      }

      final responses = await Future.wait([
        safeGet(uriMonthly),
        safeGet(uriWeekly),
      ]);

      final Map<String, Map<String, dynamic>> rawDaysByDate = {};

      for (final res in responses) {
        if (res == null || res.statusCode != 200) continue;
        try {
          final json = jsonDecode(res.body) as Map<String, dynamic>;
          final data = json['data'] as List<dynamic>?;
          if (data != null) {
            for (final raw in data) {
              final day = raw as Map<String, dynamic>;
              final rawDate = (day['date'] as String? ?? '').split('T').first;
              if (rawDate.isNotEmpty && !rawDaysByDate.containsKey(rawDate)) {
                rawDaysByDate[rawDate] = day;
              }
            }
          }
        } catch (_) {}
      }

      if (rawDaysByDate.isEmpty) return null;

      final now = DateTime.now();
      final todayStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final sortedDates = rawDaysByDate.keys.toList()..sort();
      final futureDates =
          sortedDates.where((d) => d.compareTo(todayStr) >= 0).take(31).toList();

      final targetDates =
          futureDates.isNotEmpty ? futureDates : sortedDates.take(31).toList();

      final List<PrayerSchedule> days = [];
      for (int i = 0; i < targetDates.length; i++) {
        final dStr = targetDates[i];
        final dayMap = rawDaysByDate[dStr]!;
        final parsed =
            _parseDay(dayMap, city: city, country: country, dayIndex: i);
        if (parsed != null) {
          days.add(parsed);
        }
      }

      if (days.isEmpty) return null;

      return WeeklySchedule(
        city: city,
        country: country,
        method: CalculationMethod.diyanet,
        days: days,
      );
    } catch (_) {
      return null;
    }
  }

  PrayerSchedule? _parseDay(
    Map<String, dynamic> day, {
    required String city,
    required String country,
    required int dayIndex,
  }) {
    try {
      final times = day['times'] as Map<String, dynamic>?;
      if (times == null) return null;

      final hijri = day['hijri_date'] as Map<String, dynamic>?;
      final rawDateStr = day['date'] as String?;

      DateTime targetDate;
      if (rawDateStr != null && rawDateStr.isNotEmpty) {
        final datePart = rawDateStr.split('T').first;
        final parts = datePart.split('-');
        if (parts.length >= 3) {
          final y = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          final d = int.tryParse(parts[2]);
          if (y != null && m != null && d != null) {
            targetDate = DateTime(y, m, d);
          } else {
            final base = DateTime.now().add(Duration(days: dayIndex));
            targetDate = DateTime(base.year, base.month, base.day);
          }
        } else {
          final base = DateTime.now().add(Duration(days: dayIndex));
          targetDate = DateTime(base.year, base.month, base.day);
        }
      } else {
        final base = DateTime.now().add(Duration(days: dayIndex));
        targetDate = DateTime(base.year, base.month, base.day);
      }

      final items = [
        PrayerItem(
          type: PrayerType.fajr,
          time: times['imsak'] as String,
          dateTime: _parseTime(times['imsak'] as String, targetDate),
        ),
        PrayerItem(
          type: PrayerType.sunrise,
          time: times['gunes'] as String,
          dateTime: _parseTime(times['gunes'] as String, targetDate),
        ),
        PrayerItem(
          type: PrayerType.dhuhr,
          time: times['ogle'] as String,
          dateTime: _parseTime(times['ogle'] as String, targetDate),
        ),
        PrayerItem(
          type: PrayerType.asr,
          time: times['ikindi'] as String,
          dateTime: _parseTime(times['ikindi'] as String, targetDate),
        ),
        PrayerItem(
          type: PrayerType.maghrib,
          time: times['aksam'] as String,
          dateTime: _parseTime(times['aksam'] as String, targetDate),
        ),
        PrayerItem(
          type: PrayerType.isha,
          time: times['yatsi'] as String,
          dateTime: _parseTime(times['yatsi'] as String, targetDate),
        ),
      ];

      final hijriStr = hijri != null ? '${hijri['full_date']} AH' : '';

      return PrayerSchedule(
        city: city,
        country: country,
        method: CalculationMethod.diyanet,
        hijriDate: hijriStr,
        gregorianDate:
            '${targetDate.day.toString().padLeft(2, '0')}.${targetDate.month.toString().padLeft(2, '0')}.${targetDate.year}',
        date: targetDate,
        items: items,
      );
    } catch (_) {
      return null;
    }
  }
}
