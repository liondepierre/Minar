import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/calculation_method.dart';
import '../../models/prayer_type.dart';
import '../../services/storage_service.dart';
import '../../services/system_health_service.dart';
import '../../services/update_service.dart';
import '../../state/prayer_controller.dart';
import '../theme.dart';
import 'kerahat_sheet.dart';
import 'minar_picker_sheet.dart';

const Map<String, List<String>> _popularLocations = {
  'Japan': [
    'Tokyo',
    'Osaka',
    'Kyoto',
    'Yokohama',
    'Nagoya',
    'Sapporo',
    'Fukuoka',
    'Kobe',
  ],
  'Türkiye': [
    'Istanbul',
    'Ankara',
    'Izmir',
    'Bursa',
    'Antalya',
    'Konya',
    'Adana',
    'Gaziantep',
    'Trabzon',
  ],
  'Germany': [
    'Berlin',
    'Munich',
    'Frankfurt',
    'Hamburg',
    'Cologne',
    'Stuttgart',
    'Düsseldorf',
  ],
  'United Kingdom': [
    'London',
    'Birmingham',
    'Manchester',
    'Leeds',
    'Glasgow',
  ],
  'Netherlands': [
    'Amsterdam',
    'Rotterdam',
    'The Hague',
    'Utrecht',
  ],
  'Sweden': [
    'Stockholm',
    'Gothenburg',
    'Malmö',
    'Uppsala',
  ],
  'Norway': [
    'Oslo',
    'Bergen',
    'Trondheim',
  ],
  'France': [
    'Paris',
    'Marseille',
    'Lyon',
  ],
  'United States': [
    'New York',
    'Chicago',
    'Los Angeles',
    'Houston',
  ],
  'Denmark': [
    'Copenhagen',
    'Aarhus',
    'Odense',
    'Aalborg',
    'Vejle',
    'Esbjerg',
  ],
};

const String _kOtherCity = 'Other city...';
const String _kOtherCountry = 'Other country...';

enum _SettingsPage { location, notifications, widgets, appearance, about }

class SettingsSheet extends StatefulWidget {
  final PrayerController controller;
  final UpdateService? updateService;
  static bool isUpdating = false;

  const SettingsSheet(
      {super.key, required this.controller, this.updateService});

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet>
    with WidgetsBindingObserver {
  bool _isDismissing = false;
  bool _showOffsets = false;
  _SettingsPage? _page;
  SystemHealthSnapshot _health = const SystemHealthSnapshot.unsupported();

  String _pageTitle(_SettingsPage page, PrayerController c) => switch (page) {
        _SettingsPage.location => c.strings.settingsLocation,
        _SettingsPage.notifications => c.strings.settingsNotifications,
        _SettingsPage.widgets => c.strings.settingsWidgets,
        _SettingsPage.appearance => c.strings.settingsAppearance,
        _SettingsPage.about => c.strings.settingsAbout,
      };

  List<Widget> _buildMenu(PrayerController c) {
    const languages = {
      'en': 'English',
      'tr': 'Türkçe',
      'da': 'Dansk',
      'de': 'Deutsch',
      'ar': 'العربية',
    };
    final entries = [
      (
        _SettingsPage.location,
        Icons.place_outlined,
        '${c.city}, ${c.country} · ${c.method.title}',
      ),
      (
        _SettingsPage.notifications,
        Icons.notifications_none_rounded,
        '${c.strings.prayerNotifications}: ${c.notificationsEnabled ? c.strings.on : c.strings.off} · '
            '${c.strings.pinnedShadeNotification}: ${c.pinnedNotificationEnabled ? c.strings.on : c.strings.off}',
      ),
      (
        _SettingsPage.widgets,
        Icons.widgets_outlined,
        c.strings.widgetStyle,
      ),
      (
        _SettingsPage.appearance,
        Icons.palette_outlined,
        languages[c.appLanguage] ?? 'English',
      ),
      (
        _SettingsPage.about,
        Icons.info_outline_rounded,
        'Minar $_appVersion',
      ),
    ];
    return [
      for (final (page, icon, summary) in entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: MinarTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _page = page),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Icon(icon, color: MinarTheme.goldWarm, size: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _pageTitle(page, c),
                            style: const TextStyle(
                              color: MinarTheme.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MinarTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: MinarTheme.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
    ];
  }

  void _dismissSheet() {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    Navigator.of(context).pop();
  }

  late String _selectedCountry;
  late String _selectedCity;
  late TextEditingController _customCityCtrl;
  late TextEditingController _customCountryCtrl;

  bool _isSyncing = false;
  bool _justSynced = false;
  String? _customCityError;
  String _appVersion = '...';
  int _appBuild = 0;
  bool _isPlayStore = false;
  late final UpdateService _updateService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateService = widget.updateService ?? UpdateService();
    final currentCountry = widget.controller.country;
    final currentCity = widget.controller.city;

    if (_popularLocations.containsKey(currentCountry)) {
      _selectedCountry = currentCountry;
      final cities = _popularLocations[currentCountry]!;
      if (cities.contains(currentCity)) {
        _selectedCity = currentCity;
      } else {
        _selectedCity = _kOtherCity;
      }
    } else {
      _selectedCountry = _kOtherCountry;
      _selectedCity = _kOtherCity;
    }

    _customCityCtrl = TextEditingController(text: currentCity);
    _customCountryCtrl = TextEditingController(text: currentCountry);
    _loadAppMetadata();
    _loadSystemHealth();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSystemHealth();
    }
  }

  Future<void> _loadSystemHealth() async {
    final snapshot = await widget.controller.systemHealth.checkHealth();
    if (!mounted) return;
    setState(() => _health = snapshot);
  }

  Future<void> _loadAppMetadata() async {
    try {
      final metadata = await _updateService.getInstalledMetadata();
      if (!mounted) return;
      setState(() {
        _appVersion =
            (metadata['version'] as String?)?.trim().isNotEmpty == true
                ? metadata['version'] as String
                : 'Unknown';
        _appBuild = (metadata['build'] as int?) ?? 0;
        _isPlayStore = (metadata['isPlayStore'] as bool?) ?? false;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _customCityCtrl.dispose();
    _customCountryCtrl.dispose();
    _updateService.close();
    super.dispose();
  }

  void _onCountryChanged(String? country) {
    if (country == null) return;
    setState(() {
      _selectedCountry = country;
      if (country == _kOtherCountry) {
        _selectedCity = _kOtherCity;
      } else {
        final cities = _popularLocations[country] ?? [];
        if (cities.isNotEmpty) {
          _selectedCity = cities.first;
          _applyLocation(_selectedCity, _selectedCountry);
        } else {
          _selectedCity = _kOtherCity;
        }
      }
    });
  }

  void _onCityChanged(String? city) {
    if (city == null) return;
    setState(() {
      _selectedCity = city;
      if (city != _kOtherCity && _selectedCountry != _kOtherCountry) {
        _applyLocation(_selectedCity, _selectedCountry);
      }
    });
  }

  Future<void> _applyLocation(String city, String country) async {
    final cleanCity = city.trim();
    final cleanCountry = country.trim();
    if (cleanCity.isEmpty || cleanCountry.isEmpty) {
      setState(() {
        _customCityError = 'Please enter a valid city and country.';
      });
      return;
    }
    final ok = await widget.controller.updateLocation(
      newCity: cleanCity,
      newCountry: cleanCountry,
      isManual: true,
    );
    if (ok && mounted) {
      setState(() {
        _customCityError = null;
        _customCityCtrl.text = widget.controller.city;
        _customCountryCtrl.text = widget.controller.country;
      });
      FocusScope.of(context).unfocus();
    } else if (!ok && mounted) {
      setState(() {
        _customCityError = widget.controller.errorMessage ??
            "Could not find '$cleanCity'. Kept previous location.";
      });
    }
  }

  Widget _buildLocationModeOption({
    required String label,
    required String caption,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final zoom = widget.controller.zoomEnhanced;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              EdgeInsets.symmetric(horizontal: 8, vertical: zoom ? 12 : 10),
          decoration: BoxDecoration(
            color: selected
                ? MinarTheme.goldWarm.withOpacity(0.16)
                : MinarTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? MinarTheme.goldWarm.withOpacity(0.8)
                  : MinarTheme.borderFaint,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: zoom ? 18 : 16,
                color:
                    selected ? MinarTheme.goldWarm : MinarTheme.textSecondary,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color:
                      selected ? MinarTheme.goldLight : MinarTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: TextStyle(
                  color: selected
                      ? MinarTheme.goldLight.withOpacity(0.8)
                      : MinarTheme.textSecondary,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomErrorBanner() {
    if (_customCityError == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        _customCityError!,
        style: TextStyle(
          color: MinarTheme.goldLight,
          fontSize: 11,
        ),
      ),
    );
  }

  Future<void> _syncSelectionFromController() async {
    final c = widget.controller;
    if (!mounted) return;
    setState(() {
      if (_popularLocations.containsKey(c.country)) {
        _selectedCountry = c.country;
        final cities = _popularLocations[c.country]!;
        _selectedCity = cities.contains(c.city) ? c.city : _kOtherCity;
      } else {
        _selectedCountry = _kOtherCountry;
        _selectedCity = _kOtherCity;
      }
      _customCityCtrl.text = c.city;
      _customCountryCtrl.text = c.country;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final zoom = c.zoomEnhanced;
        final textScale = c.zoomScale;
        final isCustomCountry = _selectedCountry == _kOtherCountry;
        final isCustomCity = _selectedCity == _kOtherCity;

        return PopScope(
          canPop: _page == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _page = null);
          },
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: SafeArea(
              top: false,
              bottom: false,
              child: Padding(
                padding: EdgeInsets.only(
                  top: (MediaQuery.of(context).size.height *
                          (zoom ? 0.08 : 0.12))
                      .clamp(64.0, 130.0),
                ),
                child: Material(
                  color: MinarTheme.surfaceSolid,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Pinned Drag Handle & Header (Pinned at top, outside scroll view)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Center(
                              child: Container(
                                width: 52,
                                height: 5,
                                decoration: BoxDecoration(
                                  color:
                                      MinarTheme.textSecondary.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                if (_page != null)
                                  IconButton(
                                    tooltip: c.strings.back,
                                    onPressed: () =>
                                        setState(() => _page = null),
                                    icon: const Icon(Icons.arrow_back_rounded,
                                        color: MinarTheme.textPrimary,
                                        size: 22),
                                  ),
                                Expanded(
                                  child: Text(
                                    _page == null
                                        ? c.strings.settings
                                        : _pageTitle(_page!, c),
                                    style: const TextStyle(
                                      color: MinarTheme.textPrimary,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: MaterialLocalizations.of(context)
                                      .closeButtonTooltip,
                                  onPressed: _dismissSheet,
                                  icon: const Icon(Icons.close_rounded,
                                      color: MinarTheme.textSecondary,
                                      size: 20),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          key: ValueKey(_page),
                          padding: EdgeInsets.only(
                            left: 20,
                            right: 20,
                            top: 4,
                            bottom:
                                MediaQuery.of(context).viewInsets.bottom + 24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_page == null) ..._buildMenu(c),
                              if (_page == _SettingsPage.location) ...[
                                // Location Mode Selector (Device Coarse, Network IP, Manual City)
                                Row(
                                  children: [
                                    _buildLocationModeOption(
                                      label: c.strings.device,
                                      caption: c.strings.deviceCaption,
                                      icon: Icons.my_location_rounded,
                                      selected: c.autoLocation &&
                                          c.locationMode == 'device',
                                      onTap: () async {
                                        await c.setLocationMode('device');
                                        await c.setAutoLocation(true);
                                        await _syncSelectionFromController();
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    _buildLocationModeOption(
                                      label: c.strings.networkIp,
                                      caption: c.strings.zeroPermissions,
                                      icon: Icons.wifi_rounded,
                                      selected: c.autoLocation &&
                                          c.locationMode != 'device',
                                      onTap: () async {
                                        await c.setLocationMode('ip');
                                        await c.setAutoLocation(true);
                                        await _syncSelectionFromController();
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    _buildLocationModeOption(
                                      label: c.strings.manualCity,
                                      caption: c.strings.pickFromList,
                                      icon: Icons.edit_location_alt_rounded,
                                      selected: !c.autoLocation,
                                      onTap: () async {
                                        await c.setAutoLocation(false);
                                        await _syncSelectionFromController();
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // Location Status / Helper Note
                                if (c.autoLocation)
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: MinarTheme.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: MinarTheme.borderFaint),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          c.locationMode == 'device'
                                              ? Icons.cell_tower_rounded
                                              : Icons.public_rounded,
                                          size: 15,
                                          color: MinarTheme.goldWarm,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            c.locationMode == 'device'
                                                ? 'Coarse cell/Wi-Fi • Zero GPS wakeups • ${c.city}, ${c.country}'
                                                : 'Network IP connection • Zero permissions • ${c.city}, ${c.country}',
                                            style: const TextStyle(
                                              color: MinarTheme.textSecondary,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                // Manual Location Selection
                                if (!c.autoLocation) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      // Country Dropdown
                                      Expanded(
                                        child: MinarSelectField(
                                          compact: true,
                                          label: isCustomCountry
                                              ? _kOtherCountry
                                              : _selectedCountry,
                                          onTap: () async {
                                            final current = isCustomCountry
                                                ? _kOtherCountry
                                                : _selectedCountry;
                                            final selected =
                                                await showMinarPickerSheet<
                                                    String>(
                                              context: context,
                                              title: c.strings.selectCountry,
                                              selectedValue: current,
                                              options: [
                                                for (final cnt
                                                    in _popularLocations.keys)
                                                  MinarPickerOption(
                                                    value: cnt,
                                                    label: cnt,
                                                  ),
                                                const MinarPickerOption(
                                                  value: _kOtherCountry,
                                                  label: _kOtherCountry,
                                                  isAccentLabel: true,
                                                ),
                                              ],
                                            );
                                            if (selected != null) {
                                              _onCountryChanged(selected);
                                            }
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),

                                      // City Dropdown (only when country is recognized)
                                      if (!isCustomCountry)
                                        Expanded(
                                          child: MinarSelectField(
                                            compact: true,
                                            label: isCustomCity
                                                ? _kOtherCity
                                                : _selectedCity,
                                            onTap: () async {
                                              final current = isCustomCity
                                                  ? _kOtherCity
                                                  : _selectedCity;
                                              final selected =
                                                  await showMinarPickerSheet<
                                                      String>(
                                                context: context,
                                                title: c.strings.selectCity,
                                                selectedValue: current,
                                                options: [
                                                  for (final city
                                                      in _popularLocations[
                                                              _selectedCountry] ??
                                                          const <String>[])
                                                    MinarPickerOption(
                                                      value: city,
                                                      label: city,
                                                    ),
                                                  const MinarPickerOption(
                                                    value: _kOtherCity,
                                                    label: _kOtherCity,
                                                    isAccentLabel: true,
                                                  ),
                                                ],
                                              );
                                              if (selected != null) {
                                                _onCityChanged(selected);
                                              }
                                            },
                                          ),
                                        ),
                                    ],
                                  ),

                                  // Case 1: Known Country, custom City (ONLY 1 input!)
                                  if (!isCustomCountry && isCustomCity) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _customCityCtrl,
                                            onSubmitted: (val) =>
                                                _applyLocation(
                                                    val, _selectedCountry),
                                            decoration: InputDecoration(
                                              hintText:
                                                  '${c.strings.selectCity}: $_selectedCountry...',
                                              hintStyle: const TextStyle(
                                                color: MinarTheme.textSecondary,
                                                fontSize: 13,
                                              ),
                                              filled: true,
                                              fillColor:
                                                  MinarTheme.surfaceSubtle,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 10,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                            style: const TextStyle(
                                              color: MinarTheme.textPrimary,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          onPressed: () {
                                            _applyLocation(
                                              _customCityCtrl.text,
                                              _selectedCountry,
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                MinarTheme.goldWarm,
                                            foregroundColor:
                                                MinarTheme.midnightBottom,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 12,
                                            ),
                                          ),
                                          child: Text(c.strings.apply,
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                    _buildCustomErrorBanner(),
                                  ],

                                  // Case 2: Other Country (User selected Other Country)
                                  if (isCustomCountry) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _customCityCtrl,
                                            onSubmitted: (_) => _applyLocation(
                                              _customCityCtrl.text,
                                              _customCountryCtrl.text,
                                            ),
                                            decoration: InputDecoration(
                                              hintText:
                                                  c.strings.customCityName,
                                              hintStyle: const TextStyle(
                                                color: MinarTheme.textSecondary,
                                                fontSize: 13,
                                              ),
                                              filled: true,
                                              fillColor:
                                                  MinarTheme.surfaceSubtle,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 10,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                            style: const TextStyle(
                                              color: MinarTheme.textPrimary,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: _customCountryCtrl,
                                            onSubmitted: (_) => _applyLocation(
                                              _customCityCtrl.text,
                                              _customCountryCtrl.text,
                                            ),
                                            decoration: InputDecoration(
                                              hintText:
                                                  c.strings.customCountryName,
                                              hintStyle: const TextStyle(
                                                color: MinarTheme.textSecondary,
                                                fontSize: 13,
                                              ),
                                              filled: true,
                                              fillColor:
                                                  MinarTheme.surfaceSubtle,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 10,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                            style: const TextStyle(
                                              color: MinarTheme.textPrimary,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed: () {
                                          _applyLocation(
                                            _customCityCtrl.text,
                                            _customCountryCtrl.text,
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: MinarTheme.goldWarm,
                                          foregroundColor:
                                              MinarTheme.midnightBottom,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 10),
                                        ),
                                        child: Text(
                                            c.strings.applyCustomLocation,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                    _buildCustomErrorBanner(),
                                  ],
                                ],

                                const SizedBox(height: 18),

                                // Calculation Method
                                Text(
                                  c.strings.calculationMethod,
                                  style: TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                MinarSelectField(
                                  label: c.method.title,
                                  onTap: () async {
                                    final selected = await showMinarPickerSheet<
                                        CalculationMethod>(
                                      context: context,
                                      title: c.strings.calculationMethod,
                                      selectedValue: c.method,
                                      options: [
                                        for (final m
                                            in CalculationMethod.values)
                                          MinarPickerOption(
                                            value: m,
                                            label: m.title,
                                          ),
                                      ],
                                    );
                                    if (selected != null) {
                                      c.updateMethod(selected);
                                    }
                                  },
                                ),
                                if (c.method != CalculationMethod.diyanet) ...[
                                  const SizedBox(height: 14),
                                  Text(
                                    c.strings.asrCalculation,
                                    style: TextStyle(
                                      color: MinarTheme.sectionHeader,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  MinarSelectField(
                                    label: c.asrMadhhab == AsrMadhhab.hanafi
                                        ? c.strings.asrHanafi
                                        : c.strings.asrStandard,
                                    onTap: () async {
                                      final selected =
                                          await showMinarPickerSheet<
                                              AsrMadhhab>(
                                        context: context,
                                        title: c.strings.asrCalculation,
                                        selectedValue: c.asrMadhhab,
                                        options: [
                                          MinarPickerOption(
                                            value: AsrMadhhab.standard,
                                            label: c.strings.asrStandard,
                                          ),
                                          MinarPickerOption(
                                            value: AsrMadhhab.hanafi,
                                            label: c.strings.asrHanafi,
                                          ),
                                        ],
                                      );
                                      if (selected != null) {
                                        c.updateAsrMadhhab(selected);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    c.strings.highLatitudeRule,
                                    style: TextStyle(
                                      color: MinarTheme.sectionHeader,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  MinarSelectField(
                                    label: switch (c.highLatitudeRule) {
                                      HighLatitudeRule.auto =>
                                        c.strings.highLatAuto,
                                      HighLatitudeRule.middleOfNight =>
                                        c.strings.highLatMiddleOfNight,
                                      HighLatitudeRule.oneSeventh =>
                                        c.strings.highLatOneSeventh,
                                      HighLatitudeRule.angleBased =>
                                        c.strings.highLatAngleBased,
                                    },
                                    onTap: () async {
                                      final selected =
                                          await showMinarPickerSheet<
                                              HighLatitudeRule>(
                                        context: context,
                                        title: c.strings.highLatitudeRule,
                                        selectedValue: c.highLatitudeRule,
                                        options: [
                                          MinarPickerOption(
                                            value: HighLatitudeRule.auto,
                                            label: c.strings.highLatAuto,
                                          ),
                                          MinarPickerOption(
                                            value:
                                                HighLatitudeRule.middleOfNight,
                                            label:
                                                c.strings.highLatMiddleOfNight,
                                          ),
                                          MinarPickerOption(
                                            value: HighLatitudeRule.oneSeventh,
                                            label: c.strings.highLatOneSeventh,
                                          ),
                                          MinarPickerOption(
                                            value: HighLatitudeRule.angleBased,
                                            label: c.strings.highLatAngleBased,
                                          ),
                                        ],
                                      );
                                      if (selected != null) {
                                        c.updateHighLatitudeRule(selected);
                                      }
                                    },
                                  ),
                                ],
                                const SizedBox(height: 14),
                                _buildTimeAdjustmentsCard(c),
                                const SizedBox(height: 16),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          c.strings.kerahatSettingTitle,
                                          style: const TextStyle(
                                            color: MinarTheme.textPrimary,
                                            fontSize: 14,
                                          ),
                                        ),
                                        subtitle: Text(
                                          c.strings.kerahatSettingCaption,
                                          style: const TextStyle(
                                            color: MinarTheme.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                        value: c.kerahatEnabled,
                                        activeThumbColor: MinarTheme.goldWarm,
                                        onChanged: (_) =>
                                            c.toggleKerahatEnabled(),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: c.strings.kerahatViewTimes,
                                      icon: const Icon(
                                        Icons.info_outline_rounded,
                                        color: MinarTheme.textSecondary,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          enableDrag: true,
                                          backgroundColor: Colors.transparent,
                                          shape: const RoundedRectangleBorder(
                                            borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(24),
                                            ),
                                          ),
                                          builder: (_) =>
                                              KerahatSheet(controller: c),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                              if (_page == _SettingsPage.appearance) ...[
                                Text(
                                  c.strings.language,
                                  style: const TextStyle(
                                      color: MinarTheme.textPrimary,
                                      fontSize: 13),
                                ),
                                const SizedBox(height: 6),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _buildLanguageChip('English', 'en', c),
                                      const SizedBox(width: 8),
                                      _buildLanguageChip('Türkçe', 'tr', c),
                                      const SizedBox(width: 8),
                                      _buildLanguageChip('Dansk', 'da', c),
                                      const SizedBox(width: 8),
                                      _buildLanguageChip('Deutsch', 'de', c),
                                      const SizedBox(width: 8),
                                      _buildLanguageChip('العربية', 'ar', c),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SwitchListTile.adaptive(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.strings.turkishPrayerNames,
                                      style: const TextStyle(
                                          color: MinarTheme.textPrimary,
                                          fontSize: 14)),
                                  subtitle: Text(
                                    c.useTurkish
                                        ? 'İmsak, Güneş, Öğle, İkindi, Akşam, Yatsı'
                                        : 'Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha',
                                    style: const TextStyle(
                                        color: MinarTheme.textSecondary,
                                        fontSize: 11),
                                  ),
                                  value: c.useTurkish,
                                  activeColor: MinarTheme.goldWarm,
                                  onChanged: (_) => c.toggleTurkishNames(),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  c.strings.zoomEnhancedMode,
                                  style: const TextStyle(
                                      color: MinarTheme.textPrimary,
                                      fontSize: 14),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  c.strings.zoomEnhancedCaption,
                                  style: const TextStyle(
                                      color: MinarTheme.textSecondary,
                                      fontSize: 11),
                                ),
                                const SizedBox(height: 6),
                                Builder(builder: (context) {
                                  final zoomOptions = {
                                    'compact': c.strings.compact,
                                    'standard': c.strings.standard,
                                    'default': c.strings.defaultZoom,
                                    'medium': c.strings.medium,
                                    'large': c.strings.large,
                                    'xlarge': c.strings.xlarge,
                                    'max': c.strings.maxZoom,
                                  };
                                  final current =
                                      zoomOptions.containsKey(c.zoomLevel)
                                          ? c.zoomLevel
                                          : 'default';
                                  return MinarSelectField(
                                    label: zoomOptions[current]!,
                                    onTap: () async {
                                      final selected =
                                          await showMinarPickerSheet<String>(
                                        context: context,
                                        title: c.strings.zoomEnhancedMode,
                                        selectedValue: current,
                                        options: [
                                          for (final e in zoomOptions.entries)
                                            MinarPickerOption(
                                              value: e.key,
                                              label: e.value,
                                            ),
                                        ],
                                      );
                                      if (selected != null) {
                                        c.setZoomLevel(selected);
                                      }
                                    },
                                  );
                                }),
                                const SizedBox(height: 6),
                              ],
                              if (_page == _SettingsPage.notifications) ...[
                                SwitchListTile.adaptive(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.strings.prayerNotifications,
                                      style: const TextStyle(
                                          color: MinarTheme.textPrimary,
                                          fontSize: 14)),
                                  subtitle: Text(
                                    c.strings.prayerNotificationsCaption,
                                    style: const TextStyle(
                                        color: MinarTheme.textSecondary,
                                        fontSize: 11),
                                  ),
                                  value: c.notificationsEnabled,
                                  activeThumbColor: MinarTheme.goldWarm,
                                  onChanged: (_) => c.toggleNotifications(),
                                ),
                                if (c.notificationsEnabled) ...[
                                  const SizedBox(height: 4),
                                  _buildPerPrayerControls(c),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: MinarTheme.goldWarm,
                                        side: BorderSide(
                                            color: MinarTheme.goldWarm
                                                .withOpacity(0.5)),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(
                                          Icons.notifications_active,
                                          size: 16),
                                      label: Text(
                                        c.strings.sendTestNotification,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      onPressed: () async {
                                        await c.sendTestNotification();
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(c.strings
                                                  .testNotificationSent),
                                              duration:
                                                  const Duration(seconds: 2),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                ],
                                SwitchListTile.adaptive(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.strings.pinnedShadeNotification,
                                      style: const TextStyle(
                                          color: MinarTheme.textPrimary,
                                          fontSize: 14)),
                                  subtitle: Text(
                                    c.strings.pinnedShadeCaption,
                                    style: const TextStyle(
                                        color: MinarTheme.textSecondary,
                                        fontSize: 11),
                                  ),
                                  value: c.pinnedNotificationEnabled,
                                  activeThumbColor: MinarTheme.goldWarm,
                                  onChanged: (_) async {
                                    await c.togglePinnedNotification();
                                    if (context.mounted &&
                                        c.errorMessage != null) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(c.errorMessage!)),
                                      );
                                    }
                                  },
                                ),
                                if (c.pinnedNotificationEnabled) ...[
                                  _settingsDropdown(
                                    label: c.strings.pinnedStyle,
                                    value: c.pinnedNotificationStyle,
                                    options: {
                                      'next': c.strings.pinnedNext,
                                      'schedule': c.strings.pinnedSchedule,
                                      'compact': c.strings.pinnedCompact,
                                      'native': c.strings.pinnedNative,
                                      'minimal': c.strings.pinnedMinimal,
                                    },
                                    onChanged: c.setPinnedNotificationStyle,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(c.strings.pinnedAccent,
                                      style: const TextStyle(
                                          color: MinarTheme.textPrimary,
                                          fontSize: 13)),
                                  const SizedBox(height: 6),
                                  _accentPicker(
                                      c.pinnedAccent, c.setPinnedAccent),
                                  const SizedBox(height: 12),
                                  _settingsDropdown(
                                    label: c.strings.pinnedLabels,
                                    value: const {
                                      'dual',
                                      'turkish',
                                      'arabic',
                                      'english',
                                      'english_arabic',
                                      'arabic_only',
                                    }.contains(c.pinnedLabels)
                                        ? c.pinnedLabels
                                        : 'dual',
                                    options: const {
                                      'dual': 'Türkçe + English',
                                      'turkish': 'Türkçe',
                                      'arabic': 'Türkçe + العربية',
                                      'english': 'English',
                                      'english_arabic': 'English + العربية',
                                      'arabic_only': 'العربية',
                                    },
                                    onChanged: c.setPinnedLabels,
                                  ),
                                ],
                                const SizedBox(height: 18),
                                _buildHealthCard(c),
                              ],
                              if (_page == _SettingsPage.widgets) ...[
                                Text(
                                  c.strings.widgetSectionStyle,
                                  style: TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(c.strings.widgetStyle,
                                    style: const TextStyle(
                                        color: MinarTheme.textPrimary,
                                        fontSize: 13)),
                                const SizedBox(height: 6),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(children: [
                                    for (final entry in {
                                      'navy': c.strings.widgetNavy,
                                      'amoled': c.strings.widgetAmoled,
                                      'glass': c.strings.widgetGlass,
                                      'transparent':
                                          c.strings.widgetTransparent,
                                      'emerald': 'Emerald Night',
                                      'royal': 'Royal Navy',
                                      'burgundy': 'Burgundy',
                                      'slate': 'Slate',
                                      'teal': 'Deep Teal',
                                      'pixel': 'Pixel Dark',
                                    }.entries) ...[
                                      _buildThemeChip(entry.value, entry.key,
                                          c.widgetStyle, c.setWidgetStyle),
                                      const SizedBox(width: 8),
                                    ],
                                  ]),
                                ),
                                const SizedBox(height: 16),
                                Text(c.strings.widgetAccentColor,
                                    style: const TextStyle(
                                        color: MinarTheme.textPrimary,
                                        fontSize: 13)),
                                const SizedBox(height: 6),
                                _accentPicker(
                                    c.widgetAccent, c.setWidgetAccent),
                                const SizedBox(height: 16),
                                _settingsDropdown(
                                  label: c.strings.widgetTextSize,
                                  value: c.widgetTextSize,
                                  options: {
                                    'standard': c.strings.widgetStandard,
                                    'large': c.strings.widgetLarge,
                                    'xlarge': c.strings.widgetExtraLarge,
                                    'huge': c.strings.widgetHuge,
                                    'maximum': c.strings.widgetMaximum,
                                  },
                                  onChanged: c.setWidgetTextSize,
                                ),
                                const SizedBox(height: 16),
                                Text(c.strings.widgetTypography,
                                    style: const TextStyle(
                                        color: MinarTheme.textPrimary,
                                        fontSize: 13)),
                                const SizedBox(height: 6),
                                Builder(builder: (context) {
                                  final fontOptions = <String, String>{
                                    'sans': c.strings.widgetFontSans,
                                    'serif': c.strings.widgetFontSerif,
                                    'monospace': c.strings.widgetFontMono,
                                  };
                                  TextStyle previewStyle(String key,
                                      {required double size, Color? color}) {
                                    return switch (key) {
                                      'serif' => MinarTheme.fontTextStyle(
                                          'Playfair Display',
                                          baseStyle: TextStyle(
                                              color: color, fontSize: size),
                                        ),
                                      'monospace' => MinarTheme.fontTextStyle(
                                          'Space Mono',
                                          baseStyle: TextStyle(
                                              color: color, fontSize: size),
                                        ),
                                      _ => TextStyle(
                                          color: color,
                                          fontSize: size,
                                          fontFamily: null,
                                        ),
                                    };
                                  }

                                  final current =
                                      fontOptions.containsKey(c.widgetFont)
                                          ? c.widgetFont
                                          : 'sans';
                                  return MinarSelectField(
                                    label: fontOptions[current]!,
                                    labelStyle: previewStyle(
                                      current,
                                      size: 14,
                                      color: MinarTheme.textPrimary,
                                    ),
                                    onTap: () async {
                                      final selected =
                                          await showMinarPickerSheet<String>(
                                        context: context,
                                        title: c.strings.widgetTypography,
                                        selectedValue: current,
                                        options: [
                                          for (final entry
                                              in fontOptions.entries)
                                            MinarPickerOption(
                                              value: entry.key,
                                              label: entry.value,
                                              labelStyle: previewStyle(
                                                entry.key,
                                                size: 14,
                                              ),
                                              trailing: Text(
                                                '12:45',
                                                style: previewStyle(
                                                  entry.key,
                                                  size: 13,
                                                  color: MinarTheme.goldLight,
                                                ),
                                              ),
                                            ),
                                        ],
                                      );
                                      if (selected != null) {
                                        await c.setWidgetFont(selected);
                                      }
                                    },
                                  );
                                }),
                                const SizedBox(height: 22),
                                Text(
                                  c.strings.widgetSectionShow,
                                  style: TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Material(
                                  color: MinarTheme.surfaceSubtle,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                        color: MinarTheme.borderFaint),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 2),
                                    child: Column(children: [
                                      SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(c.strings.widgetHeader,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        value: c.widgetShowHeader,
                                        activeColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetShowHeader,
                                      ),
                                      Divider(
                                          height: 1,
                                          color: MinarTheme.borderFaint),
                                      SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(c.strings.widgetDualLabels,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        value: c.widgetDualLabels,
                                        activeColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetDualLabels,
                                      ),
                                      Divider(
                                          height: 1,
                                          color: MinarTheme.borderFaint),
                                      SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(c.strings.widgetArabic,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        value: c.widgetArabic,
                                        activeColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetArabic,
                                      ),
                                      Divider(
                                          height: 1,
                                          color: MinarTheme.borderFaint),
                                      SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(c.strings.widgetHijri,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        value: c.widgetHijri,
                                        activeColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetHijri,
                                      ),
                                    ]),
                                  ),
                                ),
                              ],
                              if (_page == _SettingsPage.appearance) ...[
                                const SizedBox(height: 18),

                                // App Theme & Accent Customization
                                Text(
                                  c.strings.appearanceTheme,
                                  style: const TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // App Theme Mode Picker
                                Text(
                                  c.strings.appThemePalette,
                                  style: const TextStyle(
                                      color: MinarTheme.textPrimary,
                                      fontSize: 13),
                                ),
                                const SizedBox(height: 6),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _buildAppThemeChip(
                                          'Midnight', 'midnight', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          'AMOLED Black', 'amoled', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          'Emerald Night', 'emerald', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          'Royal Navy', 'royal', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          c.strings.widgetNavy, 'navy', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          'Frosted Glass', 'glass', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          'Burgundy', 'burgundy', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip('Slate', 'slate', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          'Deep Teal', 'teal', c),
                                      const SizedBox(width: 8),
                                      _buildAppThemeChip(
                                          'Pixel Dark', 'pixel', c),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // App Accent Color Picker
                                Text(
                                  c.strings.appAccentColor,
                                  style: const TextStyle(
                                      color: MinarTheme.textPrimary,
                                      fontSize: 13),
                                ),
                                const SizedBox(height: 6),
                                _accentPicker(c.appAccent, c.setAppAccent),
                                const SizedBox(height: 18),

                                // App Typography (7 Fonts with Live Previews)
                                Text(
                                  c.strings.typography,
                                  style: const TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Builder(builder: (context) {
                                  final currentFont = MinarTheme.availableFonts
                                          .contains(c.fontFamily)
                                      ? c.fontFamily
                                      : MinarTheme.availableFonts.first;
                                  return MinarSelectField(
                                    label: currentFont,
                                    labelStyle: MinarTheme.fontTextStyle(
                                      currentFont,
                                      baseStyle: const TextStyle(
                                        color: MinarTheme.textPrimary,
                                        fontSize: 14,
                                      ),
                                    ),
                                    onTap: () async {
                                      final selected =
                                          await showMinarPickerSheet<String>(
                                        context: context,
                                        title: c.strings.typography,
                                        selectedValue: currentFont,
                                        options: [
                                          for (final font
                                              in MinarTheme.availableFonts)
                                            MinarPickerOption(
                                              value: font,
                                              label: font,
                                              labelStyle:
                                                  MinarTheme.fontTextStyle(
                                                font,
                                                baseStyle: const TextStyle(
                                                  fontSize: 14,
                                                ),
                                              ),
                                              trailing: Text(
                                                '12:45',
                                                style: MinarTheme.fontTextStyle(
                                                  font,
                                                  baseStyle: TextStyle(
                                                    color: MinarTheme.goldLight,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      );
                                      if (selected != null) {
                                        c.setFontFamily(selected);
                                      }
                                    },
                                  );
                                }),
                              ],
                              if (_page == _SettingsPage.about) ...[
                                // Cache & Storage
                                Text(
                                  c.strings.cacheAndStorage,
                                  style: const TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(c.strings.offlineSchedule,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        Text(c.strings.offlineScheduleCaption,
                                            style: const TextStyle(
                                                color: MinarTheme.textSecondary,
                                                fontSize: 11)),
                                      ],
                                    ),
                                    OutlinedButton(
                                      onPressed: _isSyncing
                                          ? null
                                          : () async {
                                              setState(() {
                                                _isSyncing = true;
                                                _justSynced = false;
                                              });
                                              await c.clearCache();
                                              if (mounted) {
                                                setState(() {
                                                  _isSyncing = false;
                                                  _justSynced = true;
                                                });
                                                Future.delayed(
                                                    const Duration(seconds: 2),
                                                    () {
                                                  if (mounted) {
                                                    setState(() =>
                                                        _justSynced = false);
                                                  }
                                                });
                                              }
                                            },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: MinarTheme.goldLight,
                                        side: BorderSide(
                                          color: _justSynced
                                              ? MinarTheme.goldWarm
                                              : MinarTheme.goldWarm
                                                  .withOpacity(0.5),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 8),
                                      ),
                                      child: _isSyncing
                                          ? SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                            Color>(
                                                        MinarTheme.goldWarm),
                                              ),
                                            )
                                          : _justSynced
                                              ? Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.check_rounded,
                                                        size: 14,
                                                        color: MinarTheme
                                                            .goldWarm),
                                                    const SizedBox(width: 4),
                                                    Text(c.strings.synced,
                                                        style: TextStyle(
                                                            fontSize: 12,
                                                            color: MinarTheme
                                                                .goldWarm)),
                                                  ],
                                                )
                                              : Text(c.strings.resync,
                                                  style: const TextStyle(
                                                      fontSize: 12)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),

                                // ABOUT & UPDATES
                                Text(
                                  c.strings.aboutAndUpdates,
                                  style: const TextStyle(
                                    color: MinarTheme.sectionHeader,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: MinarTheme.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: MinarTheme.borderFaint),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: MinarTheme.surfaceSolid,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                  color:
                                                      MinarTheme.borderFaint),
                                            ),
                                            child: Icon(Icons.nightlight_round,
                                                color: MinarTheme.goldWarm,
                                                size: 24),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  c.strings.minarPrayerTimes,
                                                  style: const TextStyle(
                                                    color:
                                                        MinarTheme.textPrimary,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Version $_appVersion (Build $_appBuild) • ${_isPlayStore ? 'Google Play' : 'Open Source'}',
                                                  style: const TextStyle(
                                                    color: MinarTheme
                                                        .textSecondary,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: () =>
                                              _checkForUpdates(context),
                                          icon: const Icon(Icons.sync_rounded,
                                              size: 16),
                                          label: Text(c.strings.checkForUpdates,
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                MinarTheme.goldWarm,
                                            foregroundColor:
                                                MinarTheme.midnightBottom,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                _buildDiagnosticsCard(context, c),
                              ],
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPerPrayerControls(PrayerController c) {
    final s = c.strings;
    const rows = [
      [PrayerType.fajr, PrayerType.sunrise, PrayerType.dhuhr],
      [PrayerType.asr, PrayerType.maghrib, PrayerType.isha],
    ];
    final preLabel = s.prePrayerMinutesLabel(c.prePrayerMinutes);
    final preActive = c.prePrayerMinutes > 0;
    return Container(
      decoration: BoxDecoration(
        color: MinarTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MinarTheme.borderFaint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              children: [
                for (var r = 0; r < rows.length; r++) ...[
                  if (r > 0) const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i < rows[r].length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: _buildPrayerAlertChip(rows[r][i], c)),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: MinarTheme.borderFaint),
          InkWell(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(14),
            ),
            onTap: () async {
              final selected = await showMinarPickerSheet<int>(
                context: context,
                title: s.prePrayerReminder,
                selectedValue: c.prePrayerMinutes,
                options: [
                  for (final mins in StorageService.validPrePrayerOffsets)
                    MinarPickerOption(
                      value: mins,
                      label: s.prePrayerMinutesLabel(mins),
                    ),
                ],
              );
              if (selected != null) {
                c.setPrePrayerMinutes(selected);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.prePrayerReminder,
                      style: const TextStyle(
                        color: MinarTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: preActive
                          ? MinarTheme.goldWarm.withValues(alpha: 0.16)
                          : MinarTheme.surfaceSolid,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: preActive
                            ? MinarTheme.goldWarm.withValues(alpha: 0.5)
                            : MinarTheme.borderFaint,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          preLabel,
                          style: TextStyle(
                            color: preActive
                                ? MinarTheme.goldLight
                                : MinarTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: preActive
                              ? MinarTheme.goldWarm
                              : MinarTheme.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerAlertChip(PrayerType type, PrayerController c) {
    final enabled = c.isPrayerAlertEnabled(type);
    final label = type.displayName(
      useTurkish: c.useTurkish,
      language: c.appLanguage,
    );
    return Material(
      color: enabled
          ? MinarTheme.goldWarm.withValues(alpha: 0.14)
          : MinarTheme.surfaceSolid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: enabled
              ? MinarTheme.goldWarm.withValues(alpha: 0.75)
              : MinarTheme.borderFaint,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => c.setPrayerAlertEnabled(type, !enabled),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                enabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                size: 13,
                color: enabled ? MinarTheme.goldWarm : MinarTheme.textSecondary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled
                        ? MinarTheme.goldLight
                        : MinarTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: enabled ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeAdjustmentsCard(PrayerController c) {
    final s = c.strings;
    final active = c.hasPrayerOffsets;
    return Container(
      decoration: BoxDecoration(
        color: MinarTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active
              ? MinarTheme.goldWarm.withValues(alpha: 0.4)
              : MinarTheme.borderFaint,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _showOffsets = !_showOffsets),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.timeAdjustments,
                          style: const TextStyle(
                            color: MinarTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.timeAdjustmentsCaption,
                          style: const TextStyle(
                            color: MinarTheme.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: active
                          ? MinarTheme.goldPill
                          : MinarTheme.surfaceSolid,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: active
                            ? MinarTheme.goldWarm.withValues(alpha: 0.45)
                            : MinarTheme.borderFaint,
                      ),
                    ),
                    child: Text(
                      active ? s.timeAdjustmentsActive : s.off,
                      style: TextStyle(
                        color: active
                            ? MinarTheme.goldLight
                            : MinarTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _showOffsets
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: MinarTheme.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_showOffsets) ...[
            const Divider(height: 1, color: MinarTheme.borderFaint),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.method == CalculationMethod.diyanet) ...[
                    Text(
                      s.diyanetTemkinNote,
                      style: const TextStyle(
                        color: MinarTheme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  for (final type in PrayerType.values) ...[
                    _buildOffsetRow(c, type),
                    if (type != PrayerType.isha) const SizedBox(height: 6),
                  ],
                  if (active) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => c.resetPrayerOffsets(),
                        style: TextButton.styleFrom(
                          foregroundColor: MinarTheme.goldWarm,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          s.reset,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOffsetRow(PrayerController c, PrayerType type) {
    final offset = c.prayerOffset(type);
    final label = type.displayName(
      useTurkish: c.useTurkish,
      language: c.appLanguage,
    );
    final formatted = offset > 0
        ? '+$offset${c.strings.minUnit}'
        : '$offset${c.strings.minUnit}';
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: MinarTheme.textPrimary,
              fontSize: 12.5,
            ),
          ),
        ),
        _offsetStepperButton(
          icon: Icons.remove_rounded,
          enabled: offset > StorageService.minPrayerOffset,
          tooltip: '-1 ${c.strings.minUnit} $label',
          onTap: () => c.setPrayerOffset(type, offset - 1),
        ),
        SizedBox(
          width: 48,
          child: Center(
            child: Text(
              formatted,
              style: TextStyle(
                color: offset == 0
                    ? MinarTheme.textSecondary
                    : MinarTheme.goldLight,
                fontSize: 12.5,
                fontWeight: offset == 0 ? FontWeight.w500 : FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        _offsetStepperButton(
          icon: Icons.add_rounded,
          enabled: offset < StorageService.maxPrayerOffset,
          tooltip: '+1 ${c.strings.minUnit} $label',
          onTap: () => c.setPrayerOffset(type, offset + 1),
        ),
      ],
    );
  }

  Widget _offsetStepperButton({
    required IconData icon,
    required bool enabled,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: MinarTheme.surfaceSolid,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: MinarTheme.borderFaint),
          ),
          child: Icon(
            icon,
            size: 16,
            color: enabled
                ? MinarTheme.goldWarm
                : MinarTheme.textSecondary.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }

  Widget _buildHealthCard(PrayerController c) {
    final s = c.strings;
    final daysCached = c.cachedDaysRemaining;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              s.healthSectionTitle,
              style: const TextStyle(
                color: MinarTheme.sectionHeader,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            GestureDetector(
              onTap: _loadSystemHealth,
              child: const Icon(
                Icons.refresh_rounded,
                size: 16,
                color: MinarTheme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: MinarTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MinarTheme.borderFaint),
          ),
          child: Column(
            children: [
              if (_health.isSupportedPlatform) ...[
                _healthRow(
                  label: s.healthNotifications,
                  status: _health.notificationsEnabled
                      ? s.healthStatusOk
                      : s.healthStatusActionNeeded,
                  isHealthy: _health.notificationsEnabled,
                  actionLabel: _health.notificationsEnabled ? null : s.healthFix,
                  onAction: () => c.systemHealth.openNotificationSettings(),
                ),
                const Divider(height: 14, color: MinarTheme.borderFaint),
                _healthRow(
                  label: s.healthExactAlarms,
                  status: _health.exactAlarmsAllowed
                      ? s.healthStatusOk
                      : s.healthStatusActionNeeded,
                  isHealthy: _health.exactAlarmsAllowed,
                  actionLabel: _health.exactAlarmsAllowed ? null : s.healthFix,
                  onAction: () => c.systemHealth.openExactAlarmSettings(),
                ),
                const Divider(height: 14, color: MinarTheme.borderFaint),
                _healthRow(
                  label: s.healthBattery,
                  status: _health.batteryOptimizationIgnored
                      ? s.healthStatusUnrestricted
                      : s.healthStatusRestricted,
                  isHealthy: _health.batteryOptimizationIgnored,
                  actionLabel:
                      _health.batteryOptimizationIgnored ? null : s.healthFix,
                  onAction: () => c.systemHealth.openBatterySettings(),
                ),
                const Divider(height: 14, color: MinarTheme.borderFaint),
              ],
              _healthRow(
                label: s.healthScheduleCache,
                status: s.healthCachedDays(daysCached),
                isHealthy: daysCached >= 3,
              ),
              if (_health.isSupportedPlatform) ...[
                const Divider(height: 14, color: MinarTheme.borderFaint),
                _healthRow(
                  label: s.healthBackgroundRefresh,
                  status: _health.backgroundRefreshScheduled
                      ? s.healthBackgroundScheduled
                      : s.healthStatusActionNeeded,
                  isHealthy: _health.backgroundRefreshScheduled,
                  actionLabel:
                      _health.backgroundRefreshScheduled ? null : s.healthFix,
                  onAction: () async {
                    await c.systemHealth.scheduleBackgroundRefresh();
                    await _loadSystemHealth();
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _healthRow({
    required String label,
    required String status,
    required bool isHealthy,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final dotColor =
        isHealthy ? const Color(0xFF4ADE80) : const Color(0xFFFBBF24);
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: MinarTheme.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                status,
                style: TextStyle(
                  color: isHealthy ? MinarTheme.textSecondary : dotColor,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: MinarTheme.goldWarm,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }

  String _buildDiagnosticsText(PrayerController c) {
    return SystemHealthService.buildDiagnosticsReport(
      appVersion: _appVersion,
      appBuild: _appBuild,
      method: c.method,
      locationMode: c.locationMode,
      autoLocation: c.autoLocation,
      appLanguage: c.appLanguage,
      notificationsEnabled: c.notificationsEnabled,
      prayerAlerts: c.prayerAlertPreferences,
      prePrayerMinutes: c.prePrayerMinutes,
      pinnedNotificationEnabled: c.pinnedNotificationEnabled,
      pinnedNotificationStyle: c.pinnedNotificationStyle,
      cachedDaysRemaining: c.cachedDaysRemaining,
      health: _health,
    );
  }

  Widget _buildDiagnosticsCard(BuildContext context, PrayerController c) {
    final s = c.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.feedbackAndDiagnostics,
          style: const TextStyle(
            color: MinarTheme.sectionHeader,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MinarTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MinarTheme.borderFaint),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.diagnosticsCaption,
                style: const TextStyle(
                  color: MinarTheme.textSecondary,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final report = _buildDiagnosticsText(c);
                        await Clipboard.setData(ClipboardData(text: report));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.diagnosticsCopied),
                              duration: const Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: Text(
                        s.copyDiagnostics,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MinarTheme.goldLight,
                        side: BorderSide(
                          color: MinarTheme.goldWarm.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final report = _buildDiagnosticsText(c);
                        final uri = Uri(
                          scheme: 'mailto',
                          path: 'mertaslantas@outlook.com',
                          queryParameters: {
                            'subject': 'Minar $_appVersion Feedback',
                            'body': '\n\n$report',
                          },
                        );
                        try {
                          const system = MethodChannel('com.minar.app/system');
                          await system.invokeMethod('openUrl', {
                            'url': uri.toString(),
                          });
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.mail_outline_rounded, size: 15),
                      label: Text(
                        s.sendFeedback,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MinarTheme.textPrimary,
                        side: const BorderSide(color: MinarTheme.borderFaint),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settingsDropdown({
    required String label,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String> onChanged,
  }) {
    final current = options.containsKey(value) ? value : options.keys.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style:
                const TextStyle(color: MinarTheme.textPrimary, fontSize: 13)),
        const SizedBox(height: 6),
        MinarSelectField(
          label: options[current]!,
          onTap: () async {
            final selected = await showMinarPickerSheet<String>(
              context: context,
              title: label,
              selectedValue: current,
              options: [
                for (final entry in options.entries)
                  MinarPickerOption(value: entry.key, label: entry.value),
              ],
            );
            if (selected != null) onChanged(selected);
          },
        ),
      ],
    );
  }

  Widget _buildLanguageChip(String label, String code, PrayerController c) {
    final isSelected = c.appLanguage == code;
    return GestureDetector(
      onTap: () => c.setAppLanguage(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? MinarTheme.goldWarm : MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? MinarTheme.goldLight : MinarTheme.borderFaint,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color:
                isSelected ? const Color(0xFF090E18) : MinarTheme.textPrimary,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildAppThemeChip(String label, String value, PrayerController c) {
    return _buildThemeChip(label, value, c.appTheme, c.setAppTheme);
  }

  Widget _buildThemeChip(String label, String value, String selected,
      ValueChanged<String> onChanged) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? MinarTheme.goldWarm : MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? MinarTheme.goldLight : MinarTheme.borderFaint,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color:
                isSelected ? const Color(0xFF090E18) : MinarTheme.textPrimary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _accentPicker(String selected, ValueChanged<String> onChanged) {
    const colors = {
      'gold': ('Gold', Color(0xFFE8C582)),
      'emerald': ('Emerald', Color(0xFF4ADE80)),
      'white': ('White', Colors.white),
      'blue': ('Sky Blue', Color(0xFF60A5FA)),
      'rose': ('Rose', Color(0xFFF472B6)),
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in colors.entries) ...[
            _buildAccentDot(entry.value.$1, entry.key, entry.value.$2,
                selected == entry.key, onChanged),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildAccentDot(String label, String value, Color color,
      bool isSelected, ValueChanged<String> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : MinarTheme.borderFaint,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: isSelected
                    ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 4)]
                    : null,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? MinarTheme.textPrimary
                    : MinarTheme.textSecondary,
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _openUrl(String url) async {
    try {
      const channel = MethodChannel('com.minar.app/system');
      final launched = await channel.invokeMethod<bool>('openUrl', {'url': url});
      return launched == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _openPlayStoreListing() async {
    final opened = await _openUrl('market://details?id=com.minar.app');
    if (!opened) {
      await _openUrl('https://play.google.com/store/apps/details?id=com.minar.app');
    }
  }

  void _showUpdateErrorDialog(BuildContext context, String error) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MinarTheme.surfaceSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MinarTheme.borderFaint),
        ),
        title: Text(widget.controller.strings.updateCheckFailed,
            style: const TextStyle(
                color: MinarTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        content: Text(
          '$error\n\nYou can manually check releases at:\ngithub.com/liondepierre/Minar/releases',
          style: const TextStyle(
              color: MinarTheme.textSecondary, fontSize: 12.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openUrl('https://github.com/liondepierre/Minar/releases');
            },
            style: TextButton.styleFrom(foregroundColor: MinarTheme.goldWarm),
            child: Text(widget.controller.strings.openGithub),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style:
                TextButton.styleFrom(foregroundColor: MinarTheme.textSecondary),
            child: Text(widget.controller.strings.dismiss),
          ),
        ],
      ),
    );
  }

  Future<void> _checkForUpdates(BuildContext context) async {
    var isPlayStore = _isPlayStore;
    if (_appVersion == '...') {
      try {
        final metadata = await _updateService.getInstalledMetadata();
        isPlayStore = (metadata['isPlayStore'] as bool?) ?? false;
      } catch (_) {}
    }

    if (isPlayStore) {
      await _openPlayStoreListing();
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: Card(
          color: MinarTheme.surfaceSolid,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(MinarTheme.goldWarm),
                  ),
                ),
                SizedBox(width: 16),
                Text(widget.controller.strings.checkingGithub,
                    style: const TextStyle(
                        color: MinarTheme.textPrimary, fontSize: 13.5)),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final updateResult = await _updateService.checkForUpdate();

      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      final latestTag = updateResult.release.version;
      final releaseUrl = updateResult.release.releaseUrl;
      final body = updateResult.release.notes;
      final apkUrl = updateResult.release.apkUrl;
      final isNewer = updateResult.isUpdateAvailable;

      if (!context.mounted) return;

      const updater = MethodChannel('com.minar.app/updater');
      String? cachedApkPath;
      try {
        final cacheDir = await updater.invokeMethod<String>('getCacheDir');
        if (isNewer && cacheDir != null) {
          final candidate = await _updateService.cachedApk(
              Directory(cacheDir), updateResult.release);
          if (candidate != null &&
              await updater.invokeMethod<bool>('validateApk', {
                    'filePath': candidate.path,
                    'version': latestTag,
                  }) ==
                  true) {
            cachedApkPath = candidate.path;
          }
        }
      } catch (_) {}

      if (!context.mounted) return;

      bool isDownloading = false;
      double downloadProgress = 0.0;
      bool isDownloaded = cachedApkPath != null;
      String? downloadedPath = cachedApkPath;
      String? downloadError;
      showDialog(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setDialogState) {
              Future<void> triggerInstallOnly() async {
                if (downloadedPath == null) return;
                SettingsSheet.isUpdating = true;
                try {
                  final canInstall = await updater
                          .invokeMethod<bool>('canRequestPackageInstalls') ??
                      true;
                  if (!ctx.mounted) return;
                  if (!canInstall) {
                    setDialogState(() {
                      downloadError =
                          widget.controller.strings.installPermissionNeeded;
                    });
                    await updater.invokeMethod('openInstallPermissionSettings');
                    return;
                  }
                  final launched =
                      await updater.invokeMethod<bool>('installApk', {
                    'filePath': downloadedPath,
                    'version': latestTag,
                  });
                  if (launched != true && ctx.mounted) {
                    setDialogState(() {
                      downloadError =
                          widget.controller.strings.installPermissionNeeded;
                    });
                  }
                } catch (e) {
                  if (!ctx.mounted) return;
                  setDialogState(() {
                    downloadError =
                        widget.controller.strings.installError(e.toString());
                  });
                }
              }

              Future<void> startDownloadAndInstall() async {
                final targetApkUrl = apkUrl;
                if (targetApkUrl == null) return;
                SettingsSheet.isUpdating = true;
                setDialogState(() {
                  isDownloading = true;
                  downloadProgress = 0.0;
                  downloadError = null;
                });

                try {
                  final cacheDir =
                      await updater.invokeMethod<String>('getCacheDir');
                  if (cacheDir == null) throw StateError('Cache unavailable');
                  final file = await _updateService.downloadApk(
                    Directory(cacheDir),
                    updateResult.release,
                    onProgress: (progress) {
                      if (ctx.mounted)
                        setDialogState(() => downloadProgress = progress ?? 0);
                    },
                  );
                  final valid =
                      await updater.invokeMethod<bool>('validateApk', {
                    'filePath': file.path,
                    'version': latestTag,
                  });
                  if (valid != true) {
                    await file.delete();
                    throw StateError(
                        'APK package, version, or signature does not match');
                  }
                  if (!ctx.mounted) return;
                  downloadedPath = file.path;
                  setDialogState(() {
                    isDownloading = false;
                    isDownloaded = true;
                    downloadProgress = 1.0;
                  });

                  // Trigger install
                  await triggerInstallOnly();
                } catch (e) {
                  if (!ctx.mounted) return;
                  setDialogState(() {
                    isDownloading = false;
                    downloadError =
                        '${widget.controller.strings.downloadError}\n${e is UpdateCheckException ? e.message : e.toString()}';
                  });
                }
              }

              return MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: TextScaler.linear(widget.controller.zoomScale),
                ),
                child: AlertDialog(
                  backgroundColor: MinarTheme.surfaceSolid,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: MinarTheme.borderFaint),
                  ),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: MinarTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isNewer
                              ? Icons.system_update_rounded
                              : Icons.check_circle_outline_rounded,
                          color: isNewer
                              ? MinarTheme.goldWarm
                              : MinarTheme.textSecondary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isNewer
                            ? widget.controller.strings.updateAvailable
                            : widget.controller.strings.upToDate,
                        style: const TextStyle(
                          color: MinarTheme.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isNewer
                            ? widget.controller.strings.updateAvailableMessage(
                                latestTag,
                                updateResult.installedVersion,
                              )
                            : widget.controller.strings.upToDateMessage(
                                updateResult.installedVersion,
                              ),
                        style: TextStyle(
                          color: isNewer
                              ? MinarTheme.textPrimary
                              : MinarTheme.textSecondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (isDownloading) ...[
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: downloadProgress > 0 ? downloadProgress : null,
                          backgroundColor: MinarTheme.surfaceSubtle,
                          valueColor:
                              AlwaysStoppedAnimation(MinarTheme.goldWarm),
                          borderRadius: BorderRadius.circular(4),
                          minHeight: 6,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(downloadProgress * 100).toInt()}% • ${widget.controller.strings.downloadingUpdate}',
                          style: TextStyle(
                            color: MinarTheme.goldLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ] else if (isDownloaded) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                color: MinarTheme.goldWarm, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.controller.strings.downloadComplete,
                                style: TextStyle(
                                  color: MinarTheme.goldWarm,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                      ] else ...[
                        Text(
                          isNewer && body.isNotEmpty
                              ? (body.length > 250
                                  ? '${body.substring(0, 250)}...'
                                  : body)
                              : """• Local timing engine active
• Native home screen widgets synchronized
• Battery-efficient offline timetable loaded
• GitHub: liondepierre/Minar""",
                          style: const TextStyle(
                            color: MinarTheme.textSecondary,
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ],
                      if (downloadError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          downloadError!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                  actions: [
                    if (isNewer)
                      TextButton(
                        onPressed: () => _openUrl(apkUrl ?? releaseUrl),
                        style: TextButton.styleFrom(
                            foregroundColor: MinarTheme.textSecondary),
                        child: const Text('GitHub',
                            style: TextStyle(fontSize: 12)),
                      ),
                    if (isNewer && apkUrl != null)
                      if (isDownloaded)
                        TextButton(
                          onPressed: triggerInstallOnly,
                          style: TextButton.styleFrom(
                              foregroundColor: MinarTheme.goldWarm),
                          child: Text(widget.controller.strings.installUpdate,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        )
                      else if (!isDownloading)
                        TextButton(
                          onPressed: startDownloadAndInstall,
                          style: TextButton.styleFrom(
                              foregroundColor: MinarTheme.goldWarm),
                          child: Text(widget.controller.strings.downloadApk,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                    TextButton(
                      onPressed: () {
                        SettingsSheet.isUpdating = false;
                        Navigator.pop(ctx);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: isNewer
                            ? MinarTheme.textSecondary
                            : MinarTheme.goldWarm,
                      ),
                      child: Text(
                        isNewer
                            ? widget.controller.strings.later
                            : widget.controller.strings.ok,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ).then((_) {
        SettingsSheet.isUpdating = false;
      });
    } catch (error) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final message = error is UpdateCheckException
          ? error.message
          : widget.controller.strings.couldNotReachGithub;
      _showUpdateErrorDialog(context, message);
    }
  }
}
