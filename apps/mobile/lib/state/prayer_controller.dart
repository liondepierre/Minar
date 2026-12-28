import 'dart:async';
import 'dart:io';
import 'package:flutter/widgets.dart';
import '../models/calculation_method.dart';
import '../models/prayer_schedule.dart';
import '../models/prayer_type.dart';
import '../models/weekly_schedule.dart';
import '../l10n/app_strings.dart';
import '../services/aladhan_service.dart';
import '../services/diyanet_service.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../services/system_health_service.dart';
import '../services/widget_service.dart';
import '../ui/theme.dart';
import '../utils/kerahat_times.dart';
import '../utils/qibla.dart';

class PrayerController extends ChangeNotifier with WidgetsBindingObserver {
  final StorageService _storage;
  final DiyanetService _diyanetService = DiyanetService();
  final AlAdhanService _aladhanService = AlAdhanService();
  final NotificationService _notifications;
  final SystemHealthService _systemHealth = SystemHealthService();

  WeeklySchedule? _weeklySchedule;
  PrayerSchedule? _schedule;
  WeeklySchedule? _adjustedWeeklyCache;
  PrayerSchedule? _adjustedSingleCache;
  WeeklySchedule? _remainingWeeklyCache;
  int? _remainingWeeklyDayKey;
  int _selectedDayIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _ticker;
  bool _disposed = false;

  /// Emits the current time every second so only countdown leaf widgets rebuild.
  final ValueNotifier<DateTime> clock = ValueNotifier<DateTime>(DateTime.now());
  int? _lastTickDayKey;
  DateTime? _lastNextPrayerDateTime;
  bool _lastNextPrayerIsTomorrow = false;
  KerahatWindowType? _lastActiveKerahatType;

  PrayerController(this._storage, {NotificationService? notifications})
      : _notifications = notifications ?? NotificationService() {
    WidgetsBinding.instance.addObserver(this);
    MinarTheme.applyTheme(theme: _storage.appTheme, accent: _storage.appAccent);
    _weeklySchedule = _storage.cachedWeeklySchedule;
    _schedule = _weeklySchedule?.today ??
        _storage.cachedSchedule ??
        defaultSchedule(city, country);
    if (_weeklySchedule != null || _storage.cachedSchedule != null) {
      unawaited(syncWidgets());
    }
    _startTicker();
    unawaited(_reconcilePinnedState());
    if (_storage.onboardingCompleted) {
      unawaited(_systemHealth.scheduleBackgroundRefresh());
      if (notificationsEnabled || pinnedNotificationEnabled) {
        _notifications.requestPermissions();
      }
      if (autoLocation) {
        autoDetectLocation();
      } else {
        fetchSchedule();
      }
    }
  }

  static PrayerSchedule defaultSchedule(String city, String country) {
    final now = DateTime.now();
    return PrayerSchedule(
      city: city,
      country: country,
      method: CalculationMethod.diyanet,
      hijriDate: '16 Cemaziyelahir 1448 AH',
      gregorianDate: '${now.day}.${now.month}.${now.year}',
      items: [
        PrayerItem(
          type: PrayerType.fajr,
          time: '06:03',
          dateTime: DateTime(now.year, now.month, now.day, 6, 3),
        ),
        PrayerItem(
          type: PrayerType.sunrise,
          time: '08:13',
          dateTime: DateTime(now.year, now.month, now.day, 8, 13),
        ),
        PrayerItem(
          type: PrayerType.dhuhr,
          time: '12:15',
          dateTime: DateTime(now.year, now.month, now.day, 12, 15),
        ),
        PrayerItem(
          type: PrayerType.asr,
          time: '13:46',
          dateTime: DateTime(now.year, now.month, now.day, 13, 46),
        ),
        PrayerItem(
          type: PrayerType.maghrib,
          time: '16:08',
          dateTime: DateTime(now.year, now.month, now.day, 16, 8),
        ),
        PrayerItem(
          type: PrayerType.isha,
          time: '18:02',
          dateTime: DateTime(now.year, now.month, now.day, 18, 2),
        ),
      ],
    );
  }

  void _invalidateScheduleCaches() {
    _adjustedWeeklyCache = null;
    _adjustedSingleCache = null;
    _remainingWeeklyCache = null;
    _remainingWeeklyDayKey = null;
  }

  static int _dayKey(DateTime dt) => dt.year * 10000 + dt.month * 100 + dt.day;

  WeeklySchedule? get _adjustedWeekly {
    final weekly = _weeklySchedule;
    if (weekly == null) return null;
    return _adjustedWeeklyCache ??= weekly.withOffsets(_storage.prayerOffsets);
  }

  PrayerSchedule? get _adjustedSingle {
    final single = _schedule;
    if (single == null) return null;
    return _adjustedSingleCache ??= single.withOffsets(_storage.prayerOffsets);
  }

  WeeklySchedule? get weeklySchedule {
    final weekly = _adjustedWeekly;
    if (weekly == null) return null;
    final now = DateTime.now();
    final key = _dayKey(now);
    if (_remainingWeeklyDayKey == key && _remainingWeeklyCache != null) {
      return _remainingWeeklyCache;
    }
    final today = DateTime(now.year, now.month, now.day);
    final remaining =
        weekly.days.where((day) => !day.effectiveDate.isBefore(today)).toList();
    _remainingWeeklyDayKey = key;
    if (remaining.isEmpty) {
      _remainingWeeklyCache = null;
      return null;
    }
    final result = WeeklySchedule(
      city: weekly.city,
      country: weekly.country,
      method: weekly.method,
      days: remaining,
    );
    _remainingWeeklyCache = result;
    return result;
  }

  PrayerSchedule? get schedule {
    final weekly = _adjustedWeekly;
    if (weekly != null) {
      return weekly.days
          .where((day) => day.isSameDay(DateTime.now()))
          .firstOrNull;
    }
    final single = _adjustedSingle;
    return single?.isSameDay(DateTime.now()) == true ? single : null;
  }

  int get selectedDayIndex {
    final count = weeklySchedule?.days.length ?? 1;
    return _selectedDayIndex.clamp(0, count - 1);
  }

  /// Returns the schedule currently displayed on the home screen page.
  PrayerSchedule get displayedSchedule {
    final weekly = _adjustedWeekly;
    if (weekly != null && _selectedDayIndex < weekly.days.length) {
      return weekly.days[_selectedDayIndex];
    }
    return _adjustedSingle ?? defaultSchedule(city, country);
  }

  /// Returns today's schedule.
  PrayerSchedule get effectiveSchedule {
    final weekly = _adjustedWeekly;
    if (weekly != null) {
      return weekly.effectiveSchedule();
    }
    return _adjustedSingle ?? defaultSchedule(city, country);
  }

  bool get isLoading => _isLoading;
  String? get errorMessage =>
      _errorMessage ?? (schedule == null ? strings.widgetRefresh : null);

  String get city => _storage.city;
  String get country => _storage.country;
  String? get region => _storage.region;
  List<GeocodedPlace> get recentCities => _storage.recentCities;
  double? get latitude => _storage.latitude;
  double? get longitude => _storage.longitude;
  bool get hasCoordinates =>
      latitude != null &&
      longitude != null &&
      Qibla.isValidCoordinates(latitude!, longitude!);
  CalculationMethod get method => _storage.method;
  AsrMadhhab get asrMadhhab => _storage.asrMadhhab;
  HighLatitudeRule get highLatitudeRule => _storage.highLatitudeRule;
  Map<PrayerType, int> get prayerOffsets => _storage.prayerOffsets;
  int prayerOffset(PrayerType type) => _storage.prayerOffset(type);
  bool get hasPrayerOffsets => _storage.hasPrayerOffsets;
  bool get useTurkish => _storage.useTurkishNames;
  bool get kerahatEnabled => _storage.kerahatEnabled;
  bool get showRegionalHijriEvents => _storage.showRegionalHijriEvents;
  bool get notificationsEnabled => _storage.notificationsEnabled;
  bool isPrayerAlertEnabled(PrayerType type) =>
      _storage.isPrayerAlertEnabled(type);
  Map<PrayerType, bool> get prayerAlertPreferences =>
      _storage.prayerAlertPreferences;
  int get prePrayerMinutes => _storage.prePrayerMinutes;
  bool get onboardingCompleted => _storage.onboardingCompleted;

  /// Number of days (including today) currently covered by the offline cache.
  int get cachedDaysRemaining {
    final weekly = weeklySchedule;
    if (weekly != null) return weekly.days.length;
    return schedule != null ? 1 : 0;
  }

  SystemHealthService get systemHealth => _systemHealth;
  bool get zoomEnhanced => _storage.zoomEnhanced;
  String get zoomLevel => _storage.zoomLevel;
  double get zoomScale => switch (zoomLevel) {
        'compact' => 0.90,
        'standard' => 1.00,
        'default' => 1.08,
        'medium' => 1.16,
        'large' => 1.24,
        'xlarge' => 1.32,
        'max' => 1.40,
        _ => 1.08,
      };
  bool get autoLocation => _storage.autoLocationEnabled;
  String get locationMode => _storage.locationMode;
  bool get pinnedNotificationEnabled => _storage.pinnedNotificationEnabled;
  String get pinnedNotificationStyle => _storage.pinnedNotificationStyle;
  String get fontFamily => _storage.fontFamily;

  /// Returns the live next prayer countdown.
  /// When current time is past today's Isha, accurately shows tomorrow's Fajr
  /// with tomorrow's real time and date.
  NextPrayer? get nextPrayer {
    final weekly = _adjustedWeekly;
    if (weekly != null) return weekly.nextPrayer();
    final today = schedule;
    if (today == null) return null;
    final raw = today.nextPrayer();
    if (raw != null && !raw.isTomorrowFajr) return raw;

    return raw?.isTomorrowFajr == true ? null : raw;
  }

  void selectDayIndex(int index) {
    if (_selectedDayIndex != index) {
      _selectedDayIndex = index;
      notifyListeners();
    }
  }

  void _syncClockBaseline(DateTime now) {
    _lastTickDayKey = _dayKey(now);
    final next = _nextPrayerAt(now);
    _lastNextPrayerDateTime = next?.item.dateTime;
    _lastNextPrayerIsTomorrow = next?.isTomorrowFajr ?? false;
    _lastActiveKerahatType = kerahatEnabled
        ? KerahatTimes.activeWindow(_scheduleAt(now), now)?.type
        : null;
  }

  PrayerSchedule? _scheduleAt(DateTime now) {
    final weekly = _adjustedWeekly;
    if (weekly != null) {
      return weekly.days.where((day) => day.isSameDay(now)).firstOrNull;
    }
    final single = _adjustedSingle;
    return single?.isSameDay(now) == true ? single : null;
  }

  NextPrayer? _nextPrayerAt(DateTime now) {
    final weekly = _adjustedWeekly;
    if (weekly != null) return weekly.nextPrayer(now);
    final today = _scheduleAt(now);
    if (today == null) return null;
    final raw = today.nextPrayer(now);
    if (raw != null && !raw.isTomorrowFajr) return raw;
    return raw?.isTomorrowFajr == true ? null : raw;
  }

  void _handleClockTick() {
    if (_disposed) return;
    final now = DateTime.now();
    clock.value = now;

    final dayKey = _dayKey(now);
    final dayChanged = _lastTickDayKey != null && dayKey != _lastTickDayKey;
    if (dayChanged) {
      _remainingWeeklyCache = null;
      _remainingWeeklyDayKey = null;
    }

    final next = _nextPrayerAt(now);
    final nextChanged = next?.item.dateTime != _lastNextPrayerDateTime ||
        (next?.isTomorrowFajr ?? false) != _lastNextPrayerIsTomorrow;

    final activeKerahatType = kerahatEnabled
        ? KerahatTimes.activeWindow(_scheduleAt(now), now)?.type
        : null;
    final kerahatChanged = activeKerahatType != _lastActiveKerahatType;

    _lastTickDayKey = dayKey;
    _lastNextPrayerDateTime = next?.item.dateTime;
    _lastNextPrayerIsTomorrow = next?.isTomorrowFajr ?? false;
    _lastActiveKerahatType = activeKerahatType;

    if (dayChanged || nextChanged || kerahatChanged) {
      notifyListeners();
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    final now = DateTime.now();
    clock.value = now;
    _syncClockBaseline(now);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _handleClockTick();
    });
  }

  Future<WeeklySchedule?> _fetchWeeklyForPlace({
    required String targetCity,
    required String targetCountry,
    String? targetRegion,
    String? districtId,
    double? lat,
    double? lon,
    bool allowDiyanetNameLookup = true,
    bool persistDistrictId = false,
  }) async {
    WeeklySchedule? weekly;

    if (method == CalculationMethod.diyanet &&
        ((districtId != null && districtId.isNotEmpty) ||
            allowDiyanetNameLookup)) {
      weekly = await _diyanetService.fetchWeeklyTimings(
        city: targetCity,
        country: targetCountry,
        region: targetRegion,
        districtId: districtId,
        allowDistrictLookup: allowDiyanetNameLookup,
      );
      if (weekly != null && persistDistrictId) {
        final resolvedId = districtId ??
            _diyanetService.cachedDistrictId(
              targetCity,
              country: targetCountry,
              region: targetRegion,
            );
        if (resolvedId != null && resolvedId.isNotEmpty) {
          _storage.districtId = resolvedId;
        }
      }
    }

    if (weekly != null) return weekly;

    // Coordinate-first fallback
    if (lat != null && lon != null) {
      weekly = await _aladhanService.fetchWeeklyTimingsByCoordinates(
        latitude: lat,
        longitude: lon,
        city: targetCity,
        country: targetCountry,
        method: method,
        asrMadhhab: asrMadhhab,
        highLatitudeRule: highLatitudeRule,
      );
      if (weekly != null) return weekly;
    }

    final place = await GeocodingService.resolvePlace(
      city: targetCity,
      country: targetCountry,
    );
    if (place != null) {
      _saveCoordinates(place.latitude, place.longitude);
      weekly = await _aladhanService.fetchWeeklyTimingsByCoordinates(
        latitude: place.latitude,
        longitude: place.longitude,
        city: targetCity,
        country: targetCountry,
        method: method,
        asrMadhhab: asrMadhhab,
        highLatitudeRule: highLatitudeRule,
      );
      if (weekly != null) return weekly;
    }

    return _aladhanService.fetchWeeklyTimings(
      city: targetCity,
      country: targetCountry,
      method: method,
      asrMadhhab: asrMadhhab,
      highLatitudeRule: highLatitudeRule,
    );
  }

  Future<void> _syncNotificationsAndWidgets(WeeklySchedule weekly) async {
    final adjusted = weekly.withOffsets(_storage.prayerOffsets);
    final eff = adjusted.effectiveSchedule();

    if (notificationsEnabled) {
      await _notifications.scheduleWeeklyPrayerReminders(
        adjusted,
        useTurkish: useTurkish,
        strings: strings,
        enabledPrayers: prayerAlertPreferences,
        prePrayerMinutes: prePrayerMinutes,
      );
    }
    if (pinnedNotificationEnabled) {
      await syncPinnedNotification();
    }

    // Sync native Android home screen widgets
    await WidgetService.updateWidgets(
      schedule: eff,
      nextPrayer: nextPrayer,
      useTurkish: useTurkish,
      strings: strings,
      appTheme: appTheme,
      appAccent: appAccent,
      widgetStyle: widgetStyle,
      widgetAccent: widgetAccent,
      showHeader: widgetShowHeader,
      textSize: widgetTextSize,
      widgetFont: widgetFont,
      showDualLabels: widgetDualLabels,
      showArabic: widgetArabic,
      showHijri: widgetHijri,
      days: adjusted.days.take(8).toList(),
    );
    unawaited(_systemHealth.scheduleBackgroundRefresh());
  }

  Future<void> fetchSchedule({
    bool force = false,
    double? latHint,
    double? lonHint,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final weekly = await _fetchWeeklyForPlace(
        targetCity: city,
        targetCountry: country,
        targetRegion: _storage.region,
        districtId: _storage.districtId,
        lat: latHint ?? _storage.latitude,
        lon: lonHint ?? _storage.longitude,
        persistDistrictId: true,
      );

      if (weekly != null && weekly.days.isNotEmpty) {
        _weeklySchedule = weekly;
        _storage.cachedWeeklySchedule = weekly;
        _schedule = weekly.today;
        _storage.cachedSchedule = weekly.today;
        _invalidateScheduleCaches();
        _syncClockBaseline(DateTime.now());
        _errorMessage = null;

        await _syncNotificationsAndWidgets(weekly);
      } else {
        if (_schedule == null) {
          _errorMessage = 'Offline mode. Showing saved prayer times for $city.';
        }
      }
    } catch (_) {
      if (_schedule == null) {
        _errorMessage = 'Offline mode. Showing saved prayer times for $city.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> autoDetectLocation() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final AutoLocationResult result;
    if (locationMode == 'device') {
      final outcome = await LocationService.detectCoarseDeviceLocation();
      final detected = outcome.result;
      if (detected == null) {
        _isLoading = false;
        _errorMessage = outcome.errorMessage ??
            'Could not read battery-saver device location.';
        notifyListeners();
        return false;
      }
      result = detected;
    } else {
      final detected = await LocationService.detectLocation();
      if (detected == null) {
        _isLoading = false;
        _errorMessage =
            'Could not detect location over network. Check connection or switch mode.';
        notifyListeners();
        return false;
      }
      result = detected;
    }

    _storage.autoLocationEnabled = true;
    _storage.city = GeocodingService.sanitize(result.city);
    _storage.country = GeocodingService.sanitize(result.country);
    _storage.region = null;
    _storage.districtId = null;
    _saveCoordinates(result.latitude, result.longitude);
    await fetchSchedule(
      force: true,
      latHint: result.latitude,
      lonHint: result.longitude,
    );
    return true;
  }

  void _saveCoordinates(double? lat, double? lon) {
    if (lat == null || lon == null || !Qibla.isValidCoordinates(lat, lon)) {
      _storage.setCoordinates();
      return;
    }
    // Round to 3 decimals (~100 m) to match LocationService privacy rounding.
    final roundedLat = (lat * 1000).roundToDouble() / 1000;
    final roundedLon = (lon * 1000).roundToDouble() / 1000;
    _storage.setCoordinates(latitude: roundedLat, longitude: roundedLon);
  }

  Future<void> setAutoLocation(bool enabled) async {
    if (_storage.autoLocationEnabled == enabled) return;
    _storage.autoLocationEnabled = enabled;
    if (enabled) {
      await autoDetectLocation();
    } else {
      notifyListeners();
    }
  }

  Future<void> setLocationMode(String mode) async {
    if (_storage.locationMode == mode) return;
    _storage.locationMode = mode;
    if (autoLocation) {
      await autoDetectLocation();
    } else {
      notifyListeners();
    }
  }

  void toggleZoomEnhanced() {
    _storage.zoomEnhanced = !_storage.zoomEnhanced;
    notifyListeners();
  }

  void setZoomLevel(String level) {
    _storage.zoomLevel = level;
    notifyListeners();
  }

  Future<void> sendTestNotification() async {
    await _notifications.requestPermissions();
    await _notifications.sendTestNotification(useTurkish: useTurkish);
  }

  Future<bool> selectManualPlace(GeocodedPlace place) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final diyanetDistrict = method == CalculationMethod.diyanet
          ? await _diyanetService
              .searchDistrict(
                place.city,
                expectedCountry: place.country,
                expectedRegion: place.admin1,
              )
              .catchError((_) => null)
          : null;

      final weekly = await _fetchWeeklyForPlace(
        targetCity: place.city,
        targetCountry: place.country,
        targetRegion: place.admin1,
        districtId: diyanetDistrict?.id,
        lat: place.latitude,
        lon: place.longitude,
        allowDiyanetNameLookup: false,
      );

      if (weekly == null || weekly.days.isEmpty) {
        _errorMessage = strings.cityLoadFailed(place.city);
        return false;
      }

      _storage.autoLocationEnabled = false;
      _storage.city = place.city;
      _storage.country = place.country;
      _storage.region = place.admin1;
      _storage.districtId = diyanetDistrict?.id;
      _saveCoordinates(place.latitude, place.longitude);
      _storage.addRecentCity(place);
      _weeklySchedule = weekly;
      _storage.cachedWeeklySchedule = weekly;
      _schedule = weekly.today;
      _storage.cachedSchedule = weekly.today;
      _invalidateScheduleCaches();
      _syncClockBaseline(DateTime.now());
      _errorMessage = null;

      await _syncNotificationsAndWidgets(weekly);
      return true;
    } catch (_) {
      _errorMessage = strings.cityLoadFailed(place.city);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateLocation({
    required String newCity,
    required String newCountry,
    bool isManual = true,
  }) async {
    final cleanCity = GeocodingService.sanitize(newCity);
    final cleanCountry = GeocodingService.sanitize(newCountry);

    if (cleanCity.isEmpty) {
      _errorMessage = 'Please enter a city name.';
      notifyListeners();
      return false;
    }

    if (!GeocodingService.isValidPlaceName(cleanCity)) {
      _errorMessage =
          "Invalid city '$cleanCity'. Use letters, spaces, or hyphens only.";
      notifyListeners();
      return false;
    }

    if (cleanCountry.isNotEmpty &&
        !GeocodingService.isValidPlaceName(cleanCountry)) {
      _errorMessage =
          "Invalid country '$cleanCountry'. Use letters, spaces, or hyphens only.";
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final place = await GeocodingService.resolvePlace(
        city: cleanCity,
        country: cleanCountry,
      );
      final diyanetDistrict = place == null
          ? await _diyanetService.searchDistrict(
              cleanCity,
              expectedCountry: cleanCountry,
            )
          : (method == CalculationMethod.diyanet
              ? await _diyanetService.searchDistrict(
                  place.city,
                  expectedCountry: place.country,
                  expectedRegion: place.admin1,
                )
              : null);

      if (place == null && diyanetDistrict == null) {
        _errorMessage =
            "Could not find '$cleanCity'${cleanCountry.isNotEmpty ? ' in $cleanCountry' : ''}. Kept $city.";
        return false;
      }

      final resolvedCity = place?.city ?? cleanCity;
      final resolvedCountry = (place != null && place.country.isNotEmpty)
          ? place.country
          : cleanCountry;

      final weekly = await _fetchWeeklyForPlace(
        targetCity: resolvedCity,
        targetCountry: resolvedCountry,
        targetRegion: place?.admin1,
        districtId: diyanetDistrict?.id,
        lat: place?.latitude,
        lon: place?.longitude,
        allowDiyanetNameLookup: false,
      );

      if (weekly == null || weekly.days.isEmpty) {
        _errorMessage =
            "Could not load prayer times for '$resolvedCity'. Kept $city.";
        return false;
      }

      if (isManual) {
        _storage.autoLocationEnabled = false;
      }
      _storage.city = resolvedCity;
      _storage.country = resolvedCountry;
      _storage.region = place?.admin1;
      _storage.districtId = diyanetDistrict?.id;
      _saveCoordinates(place?.latitude, place?.longitude);
      if (isManual && place != null) {
        _storage.addRecentCity(place);
      }
      _weeklySchedule = weekly;
      _storage.cachedWeeklySchedule = weekly;
      _schedule = weekly.today;
      _storage.cachedSchedule = weekly.today;
      _invalidateScheduleCaches();
      _syncClockBaseline(DateTime.now());
      _errorMessage = null;

      await _syncNotificationsAndWidgets(weekly);
      return true;
    } catch (_) {
      _errorMessage =
          "Network issue looking up '$cleanCity'. Kept previous location ($city).";
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setFontFamily(String font) {
    _storage.fontFamily = font;
    notifyListeners();
  }

  Future<void> togglePinnedNotification() async {
    _errorMessage = null;
    try {
      if (pinnedNotificationEnabled) {
        await _notifications.cancelPinnedNotification();
        _storage.pinnedNotificationEnabled = false;
      } else if (nextPrayer == null) {
        _errorMessage = 'Open Minar to update prayer times before pinning.';
      } else {
        await syncPinnedNotification(enable: true);
        _storage.pinnedNotificationEnabled = true;
      }
    } catch (error) {
      _errorMessage = 'Could not change pinned notification: $error';
    }
    notifyListeners();
  }

  Future<void> setPinnedNotificationStyle(String value) async {
    _storage.pinnedNotificationStyle = value;
    await syncPinnedNotification();
    notifyListeners();
  }

  String get pinnedTheme => _storage.pinnedTheme;
  String get pinnedAccent => _storage.pinnedAccent;
  String get pinnedLabels => _storage.pinnedLabels;

  Future<void> setPinnedTheme(String value) async {
    _storage.pinnedTheme = value;
    await syncPinnedNotification();
    notifyListeners();
  }

  Future<void> setPinnedAccent(String value) async {
    _storage.pinnedAccent = value;
    await syncPinnedNotification();
    notifyListeners();
  }

  Future<void> setPinnedLabels(String value) async {
    _storage.pinnedLabels = value;
    await syncPinnedNotification();
    notifyListeners();
  }

  Future<void> syncPinnedNotification({bool enable = false}) async {
    if ((!enable && !pinnedNotificationEnabled) || schedule == null) return;
    await _notifications.updatePinnedNotification(
      effectiveSchedule,
      nextPrayer,
      useTurkish: useTurkish,
      strings: strings,
      style: pinnedNotificationStyle,
      theme: pinnedTheme,
      accent: pinnedAccent,
      labelFormat: pinnedLabels,
      days: weeklySchedule?.days.take(8).toList(),
      alertsEnabled: notificationsEnabled,
      enable: enable,
    );
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> updateMethod(CalculationMethod newMethod) async {
    _storage.method = newMethod;
    notifyListeners();
    await fetchSchedule(force: true);
  }

  Future<void> updateAsrMadhhab(AsrMadhhab newMadhhab) async {
    if (_storage.asrMadhhab == newMadhhab) return;
    _storage.asrMadhhab = newMadhhab;
    notifyListeners();
    if (method != CalculationMethod.diyanet) {
      await fetchSchedule(force: true);
    }
  }

  Future<void> updateHighLatitudeRule(HighLatitudeRule newRule) async {
    if (_storage.highLatitudeRule == newRule) return;
    _storage.highLatitudeRule = newRule;
    notifyListeners();
    if (method != CalculationMethod.diyanet) {
      await fetchSchedule(force: true);
    }
  }

  Future<void> setPrayerOffset(PrayerType type, int minutes) async {
    final clamped = minutes.clamp(
        StorageService.minPrayerOffset, StorageService.maxPrayerOffset);
    if (_storage.prayerOffset(type) == clamped) return;
    _storage.setPrayerOffset(type, clamped);
    _invalidateScheduleCaches();
    _syncClockBaseline(DateTime.now());
    notifyListeners();
    _refreshNativeSurfaces();
    if (notificationsEnabled) {
      await _rescheduleReminders();
    }
  }

  Future<void> resetPrayerOffsets() async {
    if (!_storage.hasPrayerOffsets) return;
    _storage.resetPrayerOffsets();
    _invalidateScheduleCaches();
    _syncClockBaseline(DateTime.now());
    notifyListeners();
    _refreshNativeSurfaces();
    if (notificationsEnabled) {
      await _rescheduleReminders();
    }
  }

  Future<void> clearCache() async {
    _storage.cachedSchedule = null;
    _storage.cachedWeeklySchedule = null;
    _invalidateScheduleCaches();
    await fetchSchedule(force: true);
  }

  void toggleTurkishNames() {
    _storage.useTurkishNames = !_storage.useTurkishNames;
    _refreshNativeSurfaces();
    if (notificationsEnabled) {
      unawaited(_rescheduleReminders());
    }
    notifyListeners();
  }

  void toggleKerahatEnabled() {
    _storage.kerahatEnabled = !_storage.kerahatEnabled;
    notifyListeners();
  }

  void toggleShowRegionalHijriEvents() {
    _storage.showRegionalHijriEvents = !_storage.showRegionalHijriEvents;
    notifyListeners();
  }

  void _refreshNativeSurfaces() {
    if (_schedule == null) return;
    if (pinnedNotificationEnabled) {
      unawaited(syncPinnedNotification());
    }
    syncWidgets();
  }

  String get appTheme => _storage.appTheme;
  String get appAccent => _storage.appAccent;

  String get widgetStyle => _storage.widgetStyle;
  String get widgetAccent => _storage.widgetAccent;
  bool get widgetShowHeader => _storage.widgetShowHeader;
  String get widgetTextSize => _storage.widgetTextSize;
  String get widgetFont => _storage.widgetFont;
  bool get widgetDualLabels => _storage.widgetDualLabels;
  bool get widgetArabic => _storage.widgetArabic;
  bool get widgetHijri => _storage.widgetHijri;

  Future<void> setWidgetDualLabels(bool value) async {
    _storage.widgetDualLabels = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setWidgetArabic(bool value) async {
    _storage.widgetArabic = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setWidgetHijri(bool value) async {
    _storage.widgetHijri = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setWidgetStyle(String value) async {
    _storage.widgetStyle = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setWidgetAccent(String value) async {
    _storage.widgetAccent = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setWidgetShowHeader(bool value) async {
    _storage.widgetShowHeader = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setWidgetTextSize(String value) async {
    _storage.widgetTextSize = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setWidgetFont(String value) async {
    _storage.widgetFont = value;
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setAppTheme(String theme) async {
    _storage.appTheme = theme;
    MinarTheme.applyTheme(theme: theme, accent: appAccent);
    notifyListeners();
    await syncWidgets();
  }

  Future<void> setAppAccent(String accent) async {
    _storage.appAccent = accent;
    MinarTheme.applyTheme(theme: appTheme, accent: accent);
    notifyListeners();
    await syncWidgets();
  }

  String get appLanguage => _storage.appLanguage;

  void setAppLanguage(String lang) {
    if (_storage.appLanguage == lang) return;
    _storage.appLanguage = lang;
    if (lang == 'tr') {
      _storage.useTurkishNames = true;
    }
    _refreshNativeSurfaces();
    if (notificationsEnabled) {
      unawaited(_rescheduleReminders());
    }
    notifyListeners();
  }

  AppStrings get strings => AppStrings.get(appLanguage);

  Future<void> syncWidgets() async {
    if (_schedule == null) return;
    await WidgetService.updateWidgets(
      schedule: effectiveSchedule,
      nextPrayer: nextPrayer,
      useTurkish: useTurkish,
      strings: strings,
      appTheme: appTheme,
      appAccent: appAccent,
      widgetStyle: widgetStyle,
      widgetAccent: widgetAccent,
      showHeader: widgetShowHeader,
      textSize: widgetTextSize,
      widgetFont: widgetFont,
      showDualLabels: widgetDualLabels,
      showArabic: widgetArabic,
      showHijri: widgetHijri,
      days: weeklySchedule?.days.take(8).toList(),
    );
  }

  Future<void> _rescheduleReminders() async {
    if (!notificationsEnabled) return;
    final weekly = _adjustedWeekly;
    if (weekly != null) {
      await _notifications.scheduleWeeklyPrayerReminders(
        weekly,
        useTurkish: useTurkish,
        strings: strings,
        enabledPrayers: prayerAlertPreferences,
        prePrayerMinutes: prePrayerMinutes,
      );
    } else if (_schedule != null) {
      await _notifications.schedulePrayerReminders(
        effectiveSchedule,
        useTurkish: useTurkish,
        strings: strings,
        enabledPrayers: prayerAlertPreferences,
        prePrayerMinutes: prePrayerMinutes,
      );
    }
  }

  Future<void> toggleNotifications() async {
    _storage.notificationsEnabled = !_storage.notificationsEnabled;
    notifyListeners();
    if (_storage.notificationsEnabled) {
      await _notifications.requestPermissions();
      if (_storage.notificationsEnabled) await _rescheduleReminders();
    } else {
      await _notifications.cancelAll();
    }
    if (pinnedNotificationEnabled && _schedule != null) {
      await syncPinnedNotification();
    }
    notifyListeners();
  }

  Future<void> setPrayerAlertEnabled(PrayerType type, bool enabled) async {
    _storage.setPrayerAlertEnabled(type, enabled);
    notifyListeners();
    if (notificationsEnabled) {
      await _rescheduleReminders();
    }
  }

  Future<void> setPrePrayerMinutes(int minutes) async {
    _storage.prePrayerMinutes = minutes;
    notifyListeners();
    if (notificationsEnabled) {
      await _rescheduleReminders();
    }
  }

  Future<bool> completeOnboarding({
    required String locationChoice, // 'ip', 'device', or 'manual'
    required CalculationMethod method,
    required bool enableNotifications,
    AsrMadhhab? asrMadhhab,
    GeocodedPlace? manualPlace,
    String? manualCity,
    String? manualCountry,
  }) async {
    _storage.method = method;
    if (asrMadhhab != null) {
      _storage.asrMadhhab = asrMadhhab;
    }
    _storage.notificationsEnabled = enableNotifications;

    if (locationChoice == 'manual') {
      final bool ok;
      if (manualPlace != null) {
        ok = await selectManualPlace(manualPlace);
      } else if (manualCity != null && manualCity.trim().isNotEmpty) {
        ok = await updateLocation(
          newCity: manualCity,
          newCountry: manualCountry ?? '',
          isManual: true,
        );
      } else {
        _errorMessage = strings.selectVerifiedCityFirst;
        notifyListeners();
        return false;
      }
      if (!ok) {
        notifyListeners();
        return false;
      }
    } else {
      _storage.locationMode = locationChoice == 'device' ? 'device' : 'ip';
      _storage.autoLocationEnabled = true;
      final detected = await autoDetectLocation();
      if (!detected) {
        await fetchSchedule(force: true);
      }
    }

    _storage.onboardingCompleted = true;
    if (enableNotifications) {
      await _notifications.requestPermissions();
    }
    unawaited(_systemHealth.scheduleBackgroundRefresh());
    notifyListeners();
    return true;
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final prevDay = _lastTickDayKey;
      final prevNext = _lastNextPrayerDateTime;
      final prevTomorrow = _lastNextPrayerIsTomorrow;
      final prevKerahat = _lastActiveKerahatType;
      _startTicker();
      unawaited(_reconcilePinnedState());
      if (_lastTickDayKey != prevDay ||
          _lastNextPrayerDateTime != prevNext ||
          _lastNextPrayerIsTomorrow != prevTomorrow ||
          _lastActiveKerahatType != prevKerahat) {
        notifyListeners();
      }
    } else {
      _ticker?.cancel();
    }
  }

  Future<void> _reconcilePinnedState() async {
    if (!Platform.isAndroid || !pinnedNotificationEnabled) return;
    try {
      if (!await _notifications.pinned.isEnabled() && !_disposed) {
        _storage.pinnedNotificationEnabled = false;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('Failed to check pinned notification: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    clock.dispose();
    super.dispose();
  }
}
