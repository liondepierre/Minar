import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../services/geocoding_service.dart';
import '../../state/prayer_controller.dart';
import '../theme.dart';

/// Curated global & core Minar market cities with verified coordinates for
/// instant one-tap offline/quick selection.
const List<GeocodedPlace> kPopularCities = [
  GeocodedPlace(
    city: 'Istanbul',
    country: 'Türkiye',
    countryCode: 'TR',
    admin1: 'Istanbul',
    timezone: 'Europe/Istanbul',
    latitude: 41.0082,
    longitude: 28.9784,
    population: 15460000,
  ),
  GeocodedPlace(
    city: 'Ankara',
    country: 'Türkiye',
    countryCode: 'TR',
    admin1: 'Ankara',
    timezone: 'Europe/Istanbul',
    latitude: 39.9334,
    longitude: 32.8597,
    population: 5663000,
  ),
  GeocodedPlace(
    city: 'Izmir',
    country: 'Türkiye',
    countryCode: 'TR',
    admin1: 'Izmir',
    timezone: 'Europe/Istanbul',
    latitude: 38.4237,
    longitude: 27.1428,
    population: 2948000,
  ),
  GeocodedPlace(
    city: 'Copenhagen',
    country: 'Denmark',
    countryCode: 'DK',
    admin1: 'Capital Region',
    timezone: 'Europe/Copenhagen',
    latitude: 55.6761,
    longitude: 12.5683,
    population: 653000,
  ),
  GeocodedPlace(
    city: 'Aarhus',
    country: 'Denmark',
    countryCode: 'DK',
    admin1: 'Central Denmark',
    timezone: 'Europe/Copenhagen',
    latitude: 56.1629,
    longitude: 10.2039,
    population: 285000,
  ),
  GeocodedPlace(
    city: 'Odense',
    country: 'Denmark',
    countryCode: 'DK',
    admin1: 'South Denmark',
    timezone: 'Europe/Copenhagen',
    latitude: 55.4038,
    longitude: 10.4024,
    population: 180000,
  ),
  GeocodedPlace(
    city: 'Berlin',
    country: 'Germany',
    countryCode: 'DE',
    admin1: 'Berlin',
    timezone: 'Europe/Berlin',
    latitude: 52.5200,
    longitude: 13.4050,
    population: 3677000,
  ),
  GeocodedPlace(
    city: 'Munich',
    country: 'Germany',
    countryCode: 'DE',
    admin1: 'Bavaria',
    timezone: 'Europe/Berlin',
    latitude: 48.1351,
    longitude: 11.5820,
    population: 1488000,
  ),
  GeocodedPlace(
    city: 'London',
    country: 'United Kingdom',
    countryCode: 'GB',
    admin1: 'England',
    timezone: 'Europe/London',
    latitude: 51.5072,
    longitude: -0.1276,
    population: 8982000,
  ),
  GeocodedPlace(
    city: 'Birmingham',
    country: 'United Kingdom',
    countryCode: 'GB',
    admin1: 'England',
    timezone: 'Europe/London',
    latitude: 52.4862,
    longitude: -1.8904,
    population: 1145000,
  ),
  GeocodedPlace(
    city: 'Tokyo',
    country: 'Japan',
    countryCode: 'JP',
    admin1: 'Tokyo',
    timezone: 'Asia/Tokyo',
    latitude: 35.6762,
    longitude: 139.6503,
    population: 13960000,
  ),
  GeocodedPlace(
    city: 'Osaka',
    country: 'Japan',
    countryCode: 'JP',
    admin1: 'Osaka',
    timezone: 'Asia/Tokyo',
    latitude: 34.6937,
    longitude: 135.5023,
    population: 2752000,
  ),
  GeocodedPlace(
    city: 'New York',
    country: 'United States',
    countryCode: 'US',
    admin1: 'New York',
    timezone: 'America/New_York',
    latitude: 40.7128,
    longitude: -74.0060,
    population: 8804000,
  ),
  GeocodedPlace(
    city: 'Chicago',
    country: 'United States',
    countryCode: 'US',
    admin1: 'Illinois',
    timezone: 'America/Chicago',
    latitude: 41.8781,
    longitude: -87.6298,
    population: 2746000,
  ),
  GeocodedPlace(
    city: 'Los Angeles',
    country: 'United States',
    countryCode: 'US',
    admin1: 'California',
    timezone: 'America/Los_Angeles',
    latitude: 34.0522,
    longitude: -118.2437,
    population: 3898000,
  ),
  GeocodedPlace(
    city: 'Paris',
    country: 'France',
    countryCode: 'FR',
    admin1: 'Île-de-France',
    timezone: 'Europe/Paris',
    latitude: 48.8566,
    longitude: 2.3522,
    population: 2148000,
  ),
  GeocodedPlace(
    city: 'Amsterdam',
    country: 'Netherlands',
    countryCode: 'NL',
    admin1: 'North Holland',
    timezone: 'Europe/Amsterdam',
    latitude: 52.3676,
    longitude: 4.9041,
    population: 873000,
  ),
  GeocodedPlace(
    city: 'Stockholm',
    country: 'Sweden',
    countryCode: 'SE',
    admin1: 'Stockholm',
    timezone: 'Europe/Stockholm',
    latitude: 59.3293,
    longitude: 18.0686,
    population: 975000,
  ),
  GeocodedPlace(
    city: 'Oslo',
    country: 'Norway',
    countryCode: 'NO',
    admin1: 'Oslo',
    timezone: 'Europe/Oslo',
    latitude: 59.9139,
    longitude: 10.7522,
    population: 697000,
  ),
  GeocodedPlace(
    city: 'Makkah',
    country: 'Saudi Arabia',
    countryCode: 'SA',
    admin1: 'Makkah Province',
    timezone: 'Asia/Riyadh',
    latitude: 21.4225,
    longitude: 39.8262,
    population: 2427000,
  ),
  GeocodedPlace(
    city: 'Madinah',
    country: 'Saudi Arabia',
    countryCode: 'SA',
    admin1: 'Al Madinah Province',
    timezone: 'Asia/Riyadh',
    latitude: 24.4672,
    longitude: 39.6024,
    population: 1411000,
  ),
  GeocodedPlace(
    city: 'Riyadh',
    country: 'Saudi Arabia',
    countryCode: 'SA',
    admin1: 'Riyadh Region',
    timezone: 'Asia/Riyadh',
    latitude: 24.7136,
    longitude: 46.6753,
    population: 7676000,
  ),
  GeocodedPlace(
    city: 'Dubai',
    country: 'United Arab Emirates',
    countryCode: 'AE',
    admin1: 'Dubai',
    timezone: 'Asia/Dubai',
    latitude: 25.2048,
    longitude: 55.2708,
    population: 3478000,
  ),
  GeocodedPlace(
    city: 'Jakarta',
    country: 'Indonesia',
    countryCode: 'ID',
    admin1: 'Jakarta',
    timezone: 'Asia/Jakarta',
    latitude: -6.2088,
    longitude: 106.8456,
    population: 10562000,
  ),
  GeocodedPlace(
    city: 'Kuala Lumpur',
    country: 'Malaysia',
    countryCode: 'MY',
    admin1: 'Kuala Lumpur',
    timezone: 'Asia/Kuala_Lumpur',
    latitude: 3.1390,
    longitude: 101.6869,
    population: 1982000,
  ),
  GeocodedPlace(
    city: 'Cairo',
    country: 'Egypt',
    countryCode: 'EG',
    admin1: 'Cairo',
    timezone: 'Africa/Cairo',
    latitude: 30.0444,
    longitude: 31.2357,
    population: 9540000,
  ),
  GeocodedPlace(
    city: 'Karachi',
    country: 'Pakistan',
    countryCode: 'PK',
    admin1: 'Sindh',
    timezone: 'Asia/Karachi',
    latitude: 24.8607,
    longitude: 67.0011,
    population: 16093000,
  ),
  GeocodedPlace(
    city: 'Lahore',
    country: 'Pakistan',
    countryCode: 'PK',
    admin1: 'Punjab',
    timezone: 'Asia/Karachi',
    latitude: 31.5204,
    longitude: 74.3587,
    population: 13004000,
  ),
];

/// Opens a search-first modal bottom sheet allowing users to find and pick a
/// verified [GeocodedPlace] via Open-Meteo autocomplete, recent cities, or popular cities.
Future<GeocodedPlace?> showCitySearchSheet({
  required BuildContext context,
  required PrayerController controller,
  GeocodedPlace? selectedPlace,
  http.Client? client,
  Future<bool> Function(GeocodedPlace place)? onPlaceSelected,
}) {
  return showModalBottomSheet<GeocodedPlace>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CitySearchSheet(
      controller: controller,
      selectedPlace: selectedPlace,
      client: client,
      onPlaceSelected: onPlaceSelected,
    ),
  );
}

class CitySearchSheet extends StatefulWidget {
  final PrayerController controller;
  final GeocodedPlace? selectedPlace;
  final http.Client? client;
  final Future<bool> Function(GeocodedPlace place)? onPlaceSelected;

  const CitySearchSheet({
    super.key,
    required this.controller,
    this.selectedPlace,
    this.client,
    this.onPlaceSelected,
  });

  @override
  State<CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<CitySearchSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;
  int _lastQueryBucket = 0;

  bool _isSearching = false;
  bool _isNetworkError = false;
  bool _hasSearched = false;
  bool _isApplying = false;
  String? _applyError;
  List<GeocodedPlace> _results = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _query => GeocodingService.sanitize(_searchCtrl.text);

  void _onQueryChanged(String raw) {
    _debounce?.cancel();
    final clean = GeocodingService.sanitize(raw);
    final nextBucket = clean.isEmpty ? 0 : (clean.length < 2 ? 1 : 2);
    final bucketChanged = nextBucket != _lastQueryBucket;
    _lastQueryBucket = nextBucket;
    final shouldReset = clean.length < 2 &&
        (_isSearching ||
            _isNetworkError ||
            _hasSearched ||
            _results.isNotEmpty);
    final clearError = _applyError != null;
    if (bucketChanged || shouldReset || clearError) {
      setState(() {
        _applyError = null;
        if (shouldReset) {
          _requestId++;
          _isSearching = false;
          _isNetworkError = false;
          _hasSearched = false;
          _results = const [];
        }
      });
    } else if (clean.length < 2) {
      _requestId++;
    }

    if (clean.length < 2) return;

    _debounce = Timer(const Duration(milliseconds: 300), () {
      _executeSearch(clean);
    });
  }

  Future<void> _executeSearch(String query) async {
    final currentId = ++_requestId;
    setState(() {
      _isSearching = true;
      _isNetworkError = false;
    });

    final result = await GeocodingService.searchPlaces(
      query,
      language: widget.controller.appLanguage,
      count: 10,
      client: widget.client,
    );

    if (!mounted || currentId != _requestId) return;
    setState(() {
      _isSearching = false;
      _hasSearched = true;
      _isNetworkError = result.isNetworkError;
      _results = result.places;
    });
  }

  bool _isActivePlace(GeocodedPlace place) {
    if (widget.selectedPlace != null) {
      return widget.selectedPlace!.isSamePlace(place);
    }
    final activeCity = widget.controller.city;
    final activeCountry = widget.controller.country;
    final activeRegion = widget.controller.region;
    final sameName = GeocodingService.normalize(activeCity) ==
            GeocodingService.normalize(place.city) &&
        GeocodingService.countriesMatch(activeCountry, place.country);
    if (!sameName) return false;
    if (activeRegion != null &&
        place.admin1 != null &&
        GeocodingService.normalize(activeRegion) !=
            GeocodingService.normalize(place.admin1!)) {
      return false;
    }
    return true;
  }

  Future<void> _selectPlace(GeocodedPlace place) async {
    if (_isApplying) return;
    FocusScope.of(context).unfocus();

    final callback = widget.onPlaceSelected;
    if (callback == null) {
      Navigator.of(context).pop(place);
      return;
    }

    setState(() {
      _isApplying = true;
      _applyError = null;
    });

    final ok = await callback(place);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(place);
    } else {
      setState(() {
        _isApplying = false;
        _applyError = widget.controller.errorMessage ??
            widget.controller.strings.cityLoadFailed(place.city);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.strings;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isRtl = c.appLanguage == 'ar';
    final query = _query;
    final recent = c.recentCities;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(c.zoomScale),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: 16, bottom: bottomInset),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxHeight =
                  constraints.maxHeight.clamp(0.0, screenHeight * 0.85);
              return Container(
                constraints: BoxConstraints(maxHeight: maxHeight),
                decoration: BoxDecoration(
                  color: MinarTheme.surfaceSolid,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  border: const Border(
                    top: BorderSide(color: MinarTheme.borderFaint),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: MinarTheme.borderFaint,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.searchCityTitle,
                            style: const TextStyle(
                              color: MinarTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: MinarTheme.textSecondary,
                            size: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: (raw) {
                        final clean = GeocodingService.sanitize(raw);
                        if (clean.length >= 2) {
                          _debounce?.cancel();
                          _executeSearch(clean);
                        }
                      },
                      style: const TextStyle(
                        color: MinarTheme.textPrimary,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: s.searchCityHint,
                        hintStyle: const TextStyle(
                          color: MinarTheme.textSecondary,
                          fontSize: 13.5,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: MinarTheme.textSecondary,
                          size: 20,
                        ),
                        suffixIcon: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _searchCtrl,
                          builder: (context, value, _) {
                            if (value.text.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .deleteButtonTooltip,
                              onPressed: () {
                                _searchCtrl.clear();
                                _onQueryChanged('');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: MinarTheme.textSecondary,
                                size: 18,
                              ),
                            );
                          },
                        ),
                        filled: true,
                        fillColor: MinarTheme.surfaceSubtle,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: MinarTheme.borderFaint),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: MinarTheme.borderFaint),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: MinarTheme.goldWarm.withValues(alpha: 0.45),
                            width: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 2,
                    child: (_isSearching || _isApplying)
                        ? LinearProgressIndicator(
                            minHeight: 2,
                            backgroundColor: Colors.transparent,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              MinarTheme.goldWarm,
                            ),
                          )
                        : const Divider(
                            height: 1,
                            color: MinarTheme.borderFaint,
                          ),
                  ),
                  if (_applyError != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: MinarTheme.goldPill,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: MinarTheme.goldWarm.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          _applyError!,
                          style: TextStyle(
                            color: MinarTheme.goldLight,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  Flexible(
                    child: _buildBody(
                      query: query,
                      recent: recent,
                      isRtl: isRtl,
                    ),
                  ),
                ],
              ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required String query,
    required List<GeocodedPlace> recent,
    required bool isRtl,
  }) {
    final s = widget.controller.strings;

    // 1. Empty query -> Recent + Popular
    if (query.isEmpty) {
      return _buildSuggestionsList(recent: recent, isRtl: isRtl);
    }

    // 2. Single character hint
    if (query.length < 2) {
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
        children: [
          Text(
            s.typeMoreHint,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MinarTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          ..._buildSuggestionsChildren(recent: recent, isRtl: isRtl),
        ],
      );
    }

    // 3. Network error state (still offers offline Popular / Recent cities)
    if (_isNetworkError && !_isSearching) {
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: MinarTheme.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: MinarTheme.goldWarm.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 18,
                      color: MinarTheme.goldWarm,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.citySearchError,
                        style: const TextStyle(
                          color: MinarTheme.textPrimary,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => _executeSearch(query),
                    style: TextButton.styleFrom(
                      foregroundColor: MinarTheme.goldWarm,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(
                      s.retry,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ..._buildSuggestionsChildren(recent: recent, isRtl: isRtl),
        ],
      );
    }

    // 4. Zero results after completing a search
    if (_hasSearched && !_isSearching && _results.isEmpty) {
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
        children: [
          const Icon(
            Icons.location_off_rounded,
            size: 28,
            color: MinarTheme.textSecondary,
          ),
          const SizedBox(height: 10),
          Text(
            s.noCitiesFound(query),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MinarTheme.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          ..._buildSuggestionsChildren(recent: recent, isRtl: isRtl),
        ],
      );
    }

    // 5. Live search results
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 4),
      itemBuilder: (_, index) => _buildPlaceTile(_results[index], isRtl: isRtl),
    );
  }

  Widget _buildSuggestionsList({
    required List<GeocodedPlace> recent,
    required bool isRtl,
  }) {
    final s = widget.controller.strings;
    final hasRecent = recent.isNotEmpty;
    final recentHeaderIdx = hasRecent ? 0 : -1;
    final recentStartIdx = hasRecent ? 1 : 0;
    final recentEndIdx = recentStartIdx + recent.length;
    final popularHeaderIdx = hasRecent ? recentEndIdx + 1 : 0;
    final popularStartIdx = popularHeaderIdx + 1;
    final totalCount = popularStartIdx + kPopularCities.length;

    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
      itemCount: totalCount,
      itemBuilder: (_, index) {
        if (hasRecent && index == recentHeaderIdx) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _sectionHeader(s.recentCities),
          );
        }
        if (hasRecent && index >= recentStartIdx && index < recentEndIdx) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _buildPlaceTile(recent[index - recentStartIdx], isRtl: isRtl),
          );
        }
        if (hasRecent && index == recentEndIdx) {
          return const SizedBox(height: 10);
        }
        if (index == popularHeaderIdx) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _sectionHeader(s.popularCities),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _buildPlaceTile(
            kPopularCities[index - popularStartIdx],
            isRtl: isRtl,
          ),
        );
      },
    );
  }

  List<Widget> _buildSuggestionsChildren({
    required List<GeocodedPlace> recent,
    required bool isRtl,
  }) {
    final s = widget.controller.strings;
    return [
      if (recent.isNotEmpty) ...[
        _sectionHeader(s.recentCities),
        const SizedBox(height: 6),
        for (final place in recent) ...[
          _buildPlaceTile(place, isRtl: isRtl),
          const SizedBox(height: 4),
        ],
        const SizedBox(height: 14),
      ],
      _sectionHeader(s.popularCities),
      const SizedBox(height: 6),
      for (final place in kPopularCities) ...[
        _buildPlaceTile(place, isRtl: isRtl),
        const SizedBox(height: 4),
      ],
    ];
  }

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: MinarTheme.sectionHeader,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildPlaceTile(GeocodedPlace place, {required bool isRtl}) {
    final isSelected = _isActivePlace(place);
    final rawCode = place.countryCode?.trim().toUpperCase();
    final hasIsoCode = rawCode != null && rawCode.length == 2;

    return Material(
      color: isSelected
          ? MinarTheme.goldWarm.withValues(alpha: 0.14)
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? MinarTheme.goldWarm.withValues(alpha: 0.5)
              : Colors.transparent,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _isApplying ? null : () => _selectPlace(place),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? MinarTheme.goldWarm.withValues(alpha: 0.12)
                      : MinarTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: isSelected
                        ? MinarTheme.goldWarm.withValues(alpha: 0.35)
                        : MinarTheme.borderFaint,
                  ),
                ),
                child: hasIsoCode
                    ? Text(
                        rawCode,
                        style: TextStyle(
                          color: isSelected
                              ? MinarTheme.textPrimary
                              : MinarTheme.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      )
                    : const Icon(
                        Icons.location_on_outlined,
                        color: MinarTheme.textSecondary,
                        size: 14,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.city,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MinarTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      place.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MinarTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: MinarTheme.goldWarm,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
