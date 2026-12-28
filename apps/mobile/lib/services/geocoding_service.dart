import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class GeocodedPlace {
  final String city;
  final String country;
  final String? countryCode;
  final String? admin1;
  final String? timezone;
  final double latitude;
  final double longitude;
  final int? population;

  const GeocodedPlace({
    required this.city,
    required this.country,
    this.countryCode,
    this.admin1,
    this.timezone,
    required this.latitude,
    required this.longitude,
    this.population,
  });

  /// Human-readable location subtitle such as "Central Denmark, Denmark".
  String get subtitle {
    final region = admin1?.trim();
    if (region != null &&
        region.isNotEmpty &&
        GeocodingService.normalize(region) !=
            GeocodingService.normalize(city)) {
      if (country.trim().isNotEmpty) {
        return '$region, $country';
      }
      return region;
    }
    return country;
  }

  /// Derives a flag emoji from an ISO-2 uppercase country code (e.g. "DK" -> 🇩🇰).
  String get flagEmoji {
    final code = countryCode?.trim().toUpperCase();
    if (code == null || code.length != 2) return '';
    final first = code.codeUnitAt(0);
    final second = code.codeUnitAt(1);
    if (first < 65 || first > 90 || second < 65 || second > 90) return '';
    return String.fromCharCode(0x1F1E6 + (first - 65)) +
        String.fromCharCode(0x1F1E6 + (second - 65));
  }

  /// Compact coordinate readout, e.g. "56.15°N, 10.21°E".
  String get coordinatesLabel {
    final latDir = latitude >= 0 ? 'N' : 'S';
    final lonDir = longitude >= 0 ? 'E' : 'W';
    return '${latitude.abs().toStringAsFixed(2)}°$latDir, '
        '${longitude.abs().toStringAsFixed(2)}°$lonDir';
  }

  bool isSamePlace(GeocodedPlace other) {
    final sameCoords = (latitude - other.latitude).abs() < 0.05 &&
        (longitude - other.longitude).abs() < 0.05;
    final sameName = GeocodingService.normalize(city) ==
            GeocodingService.normalize(other.city) &&
        ((countryCode != null &&
                other.countryCode != null &&
                countryCode!.toUpperCase() ==
                    other.countryCode!.toUpperCase()) ||
            GeocodingService.countriesMatch(country, other.country));
    if (sameName && sameCoords) return true;
    if (sameName &&
        GeocodingService.normalize(admin1 ?? '') ==
            GeocodingService.normalize(other.admin1 ?? '')) {
      return true;
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
        'city': city,
        'country': country,
        if (countryCode != null) 'countryCode': countryCode,
        if (admin1 != null) 'admin1': admin1,
        if (timezone != null) 'timezone': timezone,
        'latitude': latitude,
        'longitude': longitude,
        if (population != null) 'population': population,
      };

  factory GeocodedPlace.fromJson(Map<String, dynamic> json) {
    return GeocodedPlace(
      city: json['city'] as String,
      country: json['country'] as String? ?? '',
      countryCode: (json['countryCode'] as String?)?.toUpperCase(),
      admin1: json['admin1'] as String?,
      timezone: json['timezone'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      population: (json['population'] as num?)?.toInt(),
    );
  }
}

class CitySearchResult {
  final List<GeocodedPlace> places;
  final bool isNetworkError;

  const CitySearchResult({
    required this.places,
    this.isNetworkError = false,
  });
}

class GeocodingService {
  static final RegExp _validPlaceRegex =
      RegExp(r"^[\p{L}][\p{L}\s\-'.]*[\p{L}]$|^[\p{L}]{2}$", unicode: true);
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  static const Set<String> _supportedLanguages = {
    'en',
    'tr',
    'da',
    'de',
    'ar',
  };

  static const Map<String, String> _normalizationReplacements = {
    'ı': 'i',
    'İ': 'i',
    'ş': 's',
    'Ş': 's',
    'ğ': 'g',
    'Ğ': 'g',
    'ü': 'u',
    'Ü': 'u',
    'ö': 'o',
    'Ö': 'o',
    'ç': 'c',
    'Ç': 'c',
    'ä': 'a',
    'Ä': 'a',
    'å': 'a',
    'Å': 'a',
    'ø': 'o',
    'Ø': 'o',
    'æ': 'ae',
    'Æ': 'ae',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'í': 'i',
    'î': 'i',
    'ó': 'o',
    'ô': 'o',
    'ú': 'u',
    'û': 'u',
    'ß': 'ss',
  };

  static const Map<String, String> _countryAliases = {
    'turkiye': 'turkey',
    'danmark': 'denmark',
    'danimarka': 'denmark',
    'deutschland': 'germany',
    'almanya': 'germany',
    'usa': 'united states',
    'us': 'united states',
    'abd': 'united states',
    'amerika': 'united states',
    'united states of america': 'united states',
    'uk': 'united kingdom',
    'gb': 'united kingdom',
    'great britain': 'united kingdom',
    'england': 'united kingdom',
    'scotland': 'united kingdom',
    'wales': 'united kingdom',
    'ingiltere': 'united kingdom',
    'birlesik krallik': 'united kingdom',
    'kanada': 'canada',
    'fransa': 'france',
    'sverige': 'sweden',
    'isvec': 'sweden',
    'norge': 'norway',
    'norvec': 'norway',
    'finlandiya': 'finland',
    'nederland': 'netherlands',
    'hollanda': 'netherlands',
    'belcika': 'belgium',
    'avusturya': 'austria',
    'isvicre': 'switzerland',
    'italya': 'italy',
    'ispanya': 'spain',
    'portekiz': 'portugal',
    'yunanistan': 'greece',
    'bulgaristan': 'bulgaria',
    'romanya': 'romania',
    'macaristan': 'hungary',
    'polonya': 'poland',
    'cek cumhuriyeti': 'czechia',
    'czech republic': 'czechia',
    'slovakya': 'slovakia',
    'slovenya': 'slovenia',
    'hirvatistan': 'croatia',
    'bosna hersek': 'bosnia and herzegovina',
    'sirbistan': 'serbia',
    'karadag': 'montenegro',
    'arnavutluk': 'albania',
    'makedonya': 'north macedonia',
    'kosova': 'kosovo',
    'irlanda': 'ireland',
    'izlanda': 'iceland',
    'luksemburg': 'luxembourg',
    'ukrayna': 'ukraine',
    'rusya': 'russia',
    'azerbaycan': 'azerbaijan',
    'kuzey kibris': 'cyprus',
    'kibris': 'cyprus',
    'estonya': 'estonia',
    'letonya': 'latvia',
    'litvanya': 'lithuania',
    'moldavya': 'moldova',
    'gurcistan': 'georgia',
    'avustralya': 'australia',
    'yeni zelanda': 'new zealand',
    'japonya': 'japan',
    'guney kore': 'south korea',
    'cin': 'china',
    'hindistan': 'india',
    'endonezya': 'indonesia',
    'malezya': 'malaysia',
    'singapur': 'singapore',
    'banglades': 'bangladesh',
    'tayland': 'thailand',
    'filipinler': 'philippines',
    'tayvan': 'taiwan',
    's. arabistan': 'saudi arabia',
    'suudi arabistan': 'saudi arabia',
    'birlesik arap emirligi': 'united arab emirates',
    'uae': 'united arab emirates',
    'katar': 'qatar',
    'kuveyt': 'kuwait',
    'bahreyn': 'bahrain',
    'umman': 'oman',
    'urdun': 'jordan',
    'lubnan': 'lebanon',
    'irak': 'iraq',
    'suriye': 'syria',
    'filistin': 'palestine',
    'kudus': 'palestine',
    'misir': 'egypt',
    'fas': 'morocco',
    'cezayir': 'algeria',
    'tunus': 'tunisia',
    'guney afrika': 'south africa',
    'brezilya': 'brazil',
    'arjantin': 'argentina',
    'meksika': 'mexico',
    'kazakistan': 'kazakhstan',
    'ozbekistan': 'uzbekistan',
    'kirgizistan': 'kyrgyzstan',
    'tacikistan': 'tajikistan',
    'afganistan': 'afghanistan',
  };

  /// Trims whitespace and collapses repeated spaces.
  static String sanitize(String input) {
    return input.trim().replaceAll(_whitespaceRegex, ' ');
  }

  /// Rejects punctuation/gibberish like "Tokyo ..dew.de." or digits while
  /// allowing valid periods inside names such as "St. Louis".
  static bool isValidPlaceName(String input) {
    final clean = sanitize(input);
    if (clean.length < 2 || clean.length > 60) return false;
    if (clean.contains('..') || clean.contains('--')) return false;
    return _validPlaceRegex.hasMatch(clean);
  }

  /// Normalizes accents & casing for strict place-name comparisons.
  static String normalize(String input) {
    final buf = StringBuffer();
    for (final rune in sanitize(input).runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_normalizationReplacements[ch] ?? ch.toLowerCase());
    }
    return buf.toString();
  }

  static bool countriesMatch(String candidate, String query) {
    final c = normalize(candidate);
    final q = normalize(query);
    if (q.isEmpty) return true;
    if (c == q) return true;

    return (_countryAliases[c] ?? c) == (_countryAliases[q] ?? q);
  }

  static GeocodedPlace? _parseOpenMeteoItem(Map<String, dynamic> item) {
    final name = item['name'] as String?;
    final lat = (item['latitude'] as num?)?.toDouble();
    final lon = (item['longitude'] as num?)?.toDouble();
    if (name == null || name.trim().isEmpty || lat == null || lon == null) {
      return null;
    }
    final rawCode = (item['country_code'] as String?)?.trim().toUpperCase();
    final country = (item['country'] as String?)?.trim() ?? '';
    final admin1 = (item['admin1'] as String?)?.trim();
    final timezone = (item['timezone'] as String?)?.trim();
    final population = (item['population'] as num?)?.toInt();

    return GeocodedPlace(
      city: name.trim(),
      country: country,
      countryCode: (rawCode != null && rawCode.isNotEmpty) ? rawCode : null,
      admin1: (admin1 != null && admin1.isNotEmpty) ? admin1 : null,
      timezone: (timezone != null && timezone.isNotEmpty) ? timezone : null,
      latitude: lat,
      longitude: lon,
      population: population,
    );
  }

  /// Searches Open-Meteo geocoding for autocomplete/disambiguation results.
  /// Deduplicates by normalized (city, admin1, countryCode) keeping highest population.
  static Future<CitySearchResult> searchPlaces(
    String query, {
    String language = 'en',
    int count = 10,
    http.Client? client,
  }) async {
    final cleanQuery = sanitize(query);
    if (cleanQuery.length < 2) {
      return const CitySearchResult(places: []);
    }

    final lang = _supportedLanguages.contains(language) ? language : 'en';
    final safeCount = count.clamp(1, 25);

    try {
      final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': cleanQuery,
        'count': '$safeCount',
        'language': lang,
        'format': 'json',
      });

      final future = client != null ? client.get(uri) : http.get(uri);
      final res = await future.timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) {
        return const CitySearchResult(places: [], isNetworkError: true);
      }

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final results = json['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        return const CitySearchResult(places: []);
      }

      final deduped = <String, GeocodedPlace>{};
      for (final raw in results) {
        if (raw is! Map<String, dynamic>) continue;
        final place = _parseOpenMeteoItem(raw);
        if (place == null) continue;

        final key =
            '${normalize(place.city)}|${normalize(place.admin1 ?? '')}|'
            '${(place.countryCode ?? normalize(place.country)).toUpperCase()}';
        final existing = deduped[key];
        if (existing == null ||
            (place.population ?? -1) > (existing.population ?? -1)) {
          deduped[key] = place;
        }
      }

      return CitySearchResult(places: deduped.values.toList());
    } catch (_) {
      return const CitySearchResult(places: [], isNetworkError: true);
    }
  }

  /// Resolves a city/village (e.g. Ejstrupholm) using fast Open-Meteo geocoding.
  static Future<GeocodedPlace?> resolvePlace({
    required String city,
    required String country,
    http.Client? client,
  }) async {
    final cleanCity = sanitize(city);
    final cleanCountry = sanitize(country);
    if (!isValidPlaceName(cleanCity)) return null;
    if (cleanCountry.isNotEmpty && !isValidPlaceName(cleanCountry)) return null;

    final result = await searchPlaces(
      cleanCity,
      language: 'en',
      count: 10,
      client: client,
    );
    if (result.isNetworkError || result.places.isEmpty) return null;

    final normQuery = normalize(cleanCity);
    for (final place in result.places) {
      if (normalize(place.city) != normQuery) continue;
      if (cleanCountry.isNotEmpty &&
          !countriesMatch(place.country, cleanCountry)) {
        continue;
      }
      return place.country.isNotEmpty
          ? place
          : GeocodedPlace(
              city: place.city,
              country: cleanCountry,
              countryCode: place.countryCode,
              admin1: place.admin1,
              timezone: place.timezone,
              latitude: place.latitude,
              longitude: place.longitude,
              population: place.population,
            );
    }
    return null;
  }
}
