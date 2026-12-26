import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calculation_method.dart';
import '../models/prayer_schedule.dart';
import '../models/prayer_type.dart';
import '../models/weekly_schedule.dart';
import 'geocoding_service.dart';

class StorageService {
  static const String _kCity = 'minar_city';
  static const String _kCountry = 'minar_country';
  static const String _kRegion = 'minar_region';
  static const String _kRecentCities = 'minar_recent_cities';
  static const int maxRecentCities = 5;
  static const String _kDistrictId = 'minar_district_id';
  static const String _kMethod = 'minar_method';
  static const String _kAsrSchool = 'minar_asr_school';
  static const String _kHighLatRule = 'minar_high_latitude_rule';
  static const String _kOffsetPrefix = 'minar_offset_';
  static const int minPrayerOffset = -15;
  static const int maxPrayerOffset = 15;
  static const String _kUseTurkish = 'minar_use_turkish';
  static const String _kNotifications = 'minar_notifications';
  static const String _kPrePrayerMinutes = 'minar_pre_prayer_minutes';
  static const String _kOnboardingCompleted = 'minar_onboarding_completed';
  static const String _kCachedSchedule = 'minar_cached_schedule';
  static const String _kCachedWeeklySchedule = 'minar_cached_weekly_schedule';
  static const String _kZoomEnhanced = 'minar_zoom_enhanced';
  static const String _kZoomLevel = 'minar_zoom_level';
  static const String _kAutoLocation = 'minar_auto_location';
  static const String _kPinnedNotification = 'minar_pinned_notification';
  static const String _kLocationMode = 'minar_location_mode';
  static const String _kFontFamily = 'minar_font_family';
  static const String _kAppTheme = 'minar_app_theme';
  static const String _kAppAccent = 'minar_app_accent';
  static const String _kAppLanguage = 'minar_app_language';
  static const String _kWidgetStyle = 'minar_widget_style_v2';
  static const String _kWidgetAccent = 'minar_widget_accent';
  static const String _kWidgetHeader = 'minar_widget_show_header';
  static const String _kWidgetTextSize = 'minar_widget_text_size';
  static const String _kWidgetFont = 'minar_widget_font';
  static const String _kWidgetDualLabels = 'minar_widget_dual_labels';
  static const String _kWidgetArabic = 'minar_widget_arabic';
  static const String _kWidgetHijri = 'minar_widget_hijri';
  static const String _kPinnedStyle = 'minar_pinned_style_v2';
  static const String _kPinnedTheme = 'minar_pinned_theme';
  static const String _kPinnedAccent = 'minar_pinned_accent';
  static const String _kPinnedLabels = 'minar_pinned_labels';
  static const String _kLatitude = 'minar_latitude';
  static const String _kLongitude = 'minar_longitude';
  static const String _kKerahatEnabled = 'minar_kerahat_enabled';
  static const String _kShowRegionalHijri = 'minar_show_regional_hijri_events';

  final SharedPreferences _prefs;
  Map<PrayerType, int>? _cachedOffsets;
  bool? _cachedHasOffsets;

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  String get city => _prefs.getString(_kCity) ?? 'Tokyo';
  set city(String value) => _prefs.setString(_kCity, value);

  String get country => _prefs.getString(_kCountry) ?? 'Japan';
  set country(String value) => _prefs.setString(_kCountry, value);

  String? get region {
    final value = _prefs.getString(_kRegion)?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  set region(String? value) {
    final clean = value?.trim();
    if (clean == null || clean.isEmpty) {
      _prefs.remove(_kRegion);
    } else {
      _prefs.setString(_kRegion, clean);
    }
  }

  List<GeocodedPlace> get recentCities {
    final raw = _prefs.getString(_kRecentCities);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = <GeocodedPlace>[];
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          try {
            parsed.add(GeocodedPlace.fromJson(item));
          } catch (_) {
            // Skip malformed entry.
          }
        }
      }
      return parsed;
    } catch (_) {
      return const [];
    }
  }

  void addRecentCity(GeocodedPlace place) {
    final rounded = GeocodedPlace(
      city: place.city,
      country: place.country,
      countryCode: place.countryCode,
      admin1: place.admin1,
      timezone: place.timezone,
      latitude: (place.latitude * 1000).roundToDouble() / 1000,
      longitude: (place.longitude * 1000).roundToDouble() / 1000,
      population: place.population,
    );
    final updated = <GeocodedPlace>[rounded];
    for (final existing in recentCities) {
      if (updated.length >= maxRecentCities) break;
      if (existing.isSamePlace(rounded)) continue;
      updated.add(existing);
    }
    _prefs.setString(
      _kRecentCities,
      jsonEncode(updated.map((p) => p.toJson()).toList()),
    );
  }

  void clearRecentCities() => _prefs.remove(_kRecentCities);

  String? get districtId => _prefs.getString(_kDistrictId);
  set districtId(String? value) {
    if (value == null) {
      _prefs.remove(_kDistrictId);
    } else {
      _prefs.setString(_kDistrictId, value);
    }
  }

  double? get latitude => _prefs.getDouble(_kLatitude);
  double? get longitude => _prefs.getDouble(_kLongitude);

  void setCoordinates({double? latitude, double? longitude}) {
    if (latitude == null || longitude == null) {
      _prefs.remove(_kLatitude);
      _prefs.remove(_kLongitude);
    } else {
      _prefs.setDouble(_kLatitude, latitude);
      _prefs.setDouble(_kLongitude, longitude);
    }
  }

  CalculationMethod get method {
    final id = _prefs.getInt(_kMethod);
    return CalculationMethod.fromId(id);
  }

  set method(CalculationMethod value) => _prefs.setInt(_kMethod, value.id);

  AsrMadhhab get asrMadhhab =>
      AsrMadhhab.fromSchool(_prefs.getInt(_kAsrSchool));
  set asrMadhhab(AsrMadhhab value) => _prefs.setInt(_kAsrSchool, value.school);

  HighLatitudeRule get highLatitudeRule =>
      HighLatitudeRule.fromId(_prefs.getInt(_kHighLatRule));
  set highLatitudeRule(HighLatitudeRule value) =>
      _prefs.setInt(_kHighLatRule, value.id);

  int prayerOffset(PrayerType type) {
    final raw = _prefs.getInt('$_kOffsetPrefix${type.name}') ?? 0;
    return raw.clamp(minPrayerOffset, maxPrayerOffset);
  }

  void setPrayerOffset(PrayerType type, int minutes) {
    final clamped = minutes.clamp(minPrayerOffset, maxPrayerOffset);
    if (clamped == 0) {
      _prefs.remove('$_kOffsetPrefix${type.name}');
    } else {
      _prefs.setInt('$_kOffsetPrefix${type.name}', clamped);
    }
    _cachedOffsets = null;
    _cachedHasOffsets = null;
  }

  Map<PrayerType, int> get prayerOffsets {
    final cached = _cachedOffsets;
    if (cached != null) return cached;
    final map = Map<PrayerType, int>.unmodifiable({
      for (final type in PrayerType.values) type: prayerOffset(type),
    });
    _cachedOffsets = map;
    return map;
  }

  bool get hasPrayerOffsets {
    final cached = _cachedHasOffsets;
    if (cached != null) return cached;
    final hasAny = prayerOffsets.values.any((v) => v != 0);
    _cachedHasOffsets = hasAny;
    return hasAny;
  }

  void resetPrayerOffsets() {
    for (final type in PrayerType.values) {
      _prefs.remove('$_kOffsetPrefix${type.name}');
    }
    _cachedOffsets = null;
    _cachedHasOffsets = null;
  }

  bool get hasExplicitTurkishNamesPreference => _prefs.containsKey(_kUseTurkish);

  bool get useTurkishNames {
    final explicit = _prefs.getBool(_kUseTurkish);
    if (explicit != null) return explicit;
    return appLanguage == 'tr' || method == CalculationMethod.diyanet;
  }

  set useTurkishNames(bool value) => _prefs.setBool(_kUseTurkish, value);

  bool get kerahatEnabled => _prefs.getBool(_kKerahatEnabled) ?? false;
  set kerahatEnabled(bool value) => _prefs.setBool(_kKerahatEnabled, value);

  /// Shows the 4 regional Kandil nights & Mawlid in the Hijri events sheet.
  /// Defaults on for Diyanet or Turkish users; off otherwise until toggled.
  bool get showRegionalHijriEvents =>
      _prefs.getBool(_kShowRegionalHijri) ??
      (method == CalculationMethod.diyanet || appLanguage == 'tr');
  set showRegionalHijriEvents(bool value) =>
      _prefs.setBool(_kShowRegionalHijri, value);

  bool get notificationsEnabled => _prefs.getBool(_kNotifications) ?? true;
  set notificationsEnabled(bool value) =>
      _prefs.setBool(_kNotifications, value);

  static const List<int> validPrePrayerOffsets = [0, 5, 10, 15, 20, 30];

  static String _alertKey(PrayerType type) => 'minar_alert_${type.name}';

  static bool defaultAlertEnabled(PrayerType type) =>
      type != PrayerType.sunrise;

  bool isPrayerAlertEnabled(PrayerType type) =>
      _prefs.getBool(_alertKey(type)) ?? defaultAlertEnabled(type);

  void setPrayerAlertEnabled(PrayerType type, bool enabled) =>
      _prefs.setBool(_alertKey(type), enabled);

  Map<PrayerType, bool> get prayerAlertPreferences => {
        for (final type in PrayerType.values) type: isPrayerAlertEnabled(type),
      };

  int get prePrayerMinutes {
    final value = _prefs.getInt(_kPrePrayerMinutes) ?? 0;
    return validPrePrayerOffsets.contains(value) ? value : 0;
  }

  set prePrayerMinutes(int value) {
    final normalized = validPrePrayerOffsets.contains(value) ? value : 0;
    _prefs.setInt(_kPrePrayerMinutes, normalized);
  }

  bool get onboardingCompleted {
    final explicit = _prefs.getBool(_kOnboardingCompleted);
    if (explicit != null) return explicit;
    // Existing installs (or tests with pre-seeded preferences) skip onboarding.
    return _prefs.getKeys().any((k) => k.startsWith('minar_'));
  }

  set onboardingCompleted(bool value) =>
      _prefs.setBool(_kOnboardingCompleted, value);

  bool get zoomEnhanced => zoomLevel != 'standard';
  set zoomEnhanced(bool value) {
    _prefs.setBool(_kZoomEnhanced, value);
    _prefs.setString(_kZoomLevel, value ? 'default' : 'standard');
  }

  String get zoomLevel {
    final saved = _prefs.getString(_kZoomLevel);
    if (saved != null) return saved;
    final legacy = _prefs.getBool(_kZoomEnhanced);
    if (legacy != null) return legacy ? 'default' : 'standard';
    return 'default'; // Default (+8%)
  }

  set zoomLevel(String value) {
    _prefs.setString(_kZoomLevel, value);
    _prefs.setBool(_kZoomEnhanced, value != 'standard');
  }

  bool get autoLocationEnabled => _prefs.getBool(_kAutoLocation) ?? true;
  set autoLocationEnabled(bool value) => _prefs.setBool(_kAutoLocation, value);

  bool get pinnedNotificationEnabled =>
      _prefs.getBool(_kPinnedNotification) ?? false;
  set pinnedNotificationEnabled(bool value) =>
      _prefs.setBool(_kPinnedNotification, value);

  String get pinnedNotificationStyle =>
      _prefs.getString(_kPinnedStyle) ?? 'next';
  set pinnedNotificationStyle(String value) =>
      _prefs.setString(_kPinnedStyle, value);

  String get pinnedTheme => _prefs.getString(_kPinnedTheme) ?? 'pixel';
  set pinnedTheme(String value) => _prefs.setString(_kPinnedTheme, value);
  String get pinnedAccent => _prefs.getString(_kPinnedAccent) ?? 'gold';
  set pinnedAccent(String value) => _prefs.setString(_kPinnedAccent, value);
  String get pinnedLabels =>
      _prefs.getString(_kPinnedLabels) ?? (useTurkishNames ? 'dual' : 'english');
  set pinnedLabels(String value) => _prefs.setString(_kPinnedLabels, value);

  String get widgetStyle => switch (_prefs.getString(_kWidgetStyle)) {
        'amoled' => 'amoled',
        'glass' => 'glass',
        'transparent' => 'transparent',
        'emerald' => 'emerald',
        'royal' => 'royal',
        'burgundy' => 'burgundy',
        'slate' => 'slate',
        'teal' => 'teal',
        'pixel' => 'pixel',
        _ => 'navy',
      };
  set widgetStyle(String value) => _prefs.setString(_kWidgetStyle, value);

  String get widgetAccent => _prefs.getString(_kWidgetAccent) ?? 'gold';
  set widgetAccent(String value) => _prefs.setString(_kWidgetAccent, value);

  bool get widgetShowHeader => _prefs.getBool(_kWidgetHeader) ?? true;
  set widgetShowHeader(bool value) => _prefs.setBool(_kWidgetHeader, value);

  String get widgetTextSize => _prefs.getString(_kWidgetTextSize) ?? 'standard';
  set widgetTextSize(String value) => _prefs.setString(_kWidgetTextSize, value);

  String get widgetFont => switch (_prefs.getString(_kWidgetFont)) {
        'serif' => 'serif',
        'monospace' => 'monospace',
        _ => 'sans',
      };
  set widgetFont(String value) => _prefs.setString(_kWidgetFont, value);

  bool get widgetDualLabels => _prefs.getBool(_kWidgetDualLabels) ?? false;
  set widgetDualLabels(bool value) => _prefs.setBool(_kWidgetDualLabels, value);

  bool get widgetArabic => _prefs.getBool(_kWidgetArabic) ?? true;
  set widgetArabic(bool value) => _prefs.setBool(_kWidgetArabic, value);

  bool get widgetHijri => _prefs.getBool(_kWidgetHijri) ?? true;
  set widgetHijri(bool value) => _prefs.setBool(_kWidgetHijri, value);

  /// Auto location mode: 'ip' (zero permission) or 'device' (coarse battery-saver)
  String get locationMode => _prefs.getString(_kLocationMode) ?? 'ip';
  set locationMode(String value) => _prefs.setString(_kLocationMode, value);

  String get fontFamily => _prefs.getString(_kFontFamily) ?? 'System Default';
  set fontFamily(String value) => _prefs.setString(_kFontFamily, value);

  PrayerSchedule? get cachedSchedule {
    final raw = _prefs.getString(_kCachedSchedule);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return PrayerSchedule.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  set cachedSchedule(PrayerSchedule? schedule) {
    if (schedule == null) {
      _prefs.remove(_kCachedSchedule);
    } else {
      _prefs.setString(_kCachedSchedule, jsonEncode(schedule.toJson()));
    }
  }

  WeeklySchedule? get cachedWeeklySchedule {
    final raw = _prefs.getString(_kCachedWeeklySchedule);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return WeeklySchedule.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  set cachedWeeklySchedule(WeeklySchedule? schedule) {
    if (schedule == null) {
      _prefs.remove(_kCachedWeeklySchedule);
    } else {
      _prefs.setString(_kCachedWeeklySchedule, jsonEncode(schedule.toJson()));
    }
  }

  /// App theme: 'midnight', 'amoled', 'emerald', 'royal'
  String get appTheme => _prefs.getString(_kAppTheme) ?? 'midnight';
  set appTheme(String value) => _prefs.setString(_kAppTheme, value);

  /// App accent: 'gold', 'emerald', 'white', 'blue', 'rose'
  String get appAccent => _prefs.getString(_kAppAccent) ?? 'gold';
  set appAccent(String value) => _prefs.setString(_kAppAccent, value);

  /// App language: 'en', 'tr', 'da', 'de', 'ar'
  String get appLanguage => _prefs.getString(_kAppLanguage) ?? 'en';
  set appLanguage(String value) => _prefs.setString(_kAppLanguage, value);
}
