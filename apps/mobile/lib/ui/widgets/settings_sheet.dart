import 'dart:async';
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
import 'city_search_sheet.dart';
import 'kerahat_sheet.dart';
import 'minar_picker_sheet.dart';
import 'minar_sheet_scaffold.dart';

part 'settings/location_page.dart';
part 'settings/notifications_page.dart';
part 'settings/widgets_page.dart';
part 'settings/appearance_page.dart';
part 'settings/about_page.dart';
part 'settings/update_dialog.dart';

enum _SettingsPage { location, notifications, widgets, appearance, about }

class SettingsSheet extends StatefulWidget {
  final PrayerController controller;
  final UpdateService? updateService;
  final ValueChanged<bool>? onUpdatingChanged;

  const SettingsSheet({
    super.key,
    required this.controller,
    this.updateService,
    this.onUpdatingChanged,
  });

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

  bool _isSyncing = false;
  bool _justSynced = false;
  String? _customCityError;
  String _appVersion = '...';
  int _appBuild = 0;
  bool _isPlayStore = false;
  bool _allowSelfUpdate = true;
  late final UpdateService _updateService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateService = widget.updateService ?? UpdateService();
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
        _allowSelfUpdate = (metadata['allowSelfUpdate'] as bool?) ?? !_isPlayStore;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _appVersion = 'Unknown');
    }
  }

  void _setUpdating(bool value) {
    widget.onUpdatingChanged?.call(value);
  }

  @override
  void dispose() {
    _setUpdating(false);
    WidgetsBinding.instance.removeObserver(this);
    _updateService.close();
    super.dispose();
  }

  Future<void> _openCitySearch() async {
    final c = widget.controller;
    final picked = await showCitySearchSheet(
      context: context,
      controller: c,
      onPlaceSelected: (place) async {
        final ok = await c.selectManualPlace(place);
        if (!mounted) return ok;
        setState(() {
          _customCityError =
              ok ? null : (c.errorMessage ?? c.strings.cityLoadFailed(place.city));
        });
        return ok;
      },
    );
    if (picked != null && mounted) {
      setState(() => _customCityError = null);
    }
  }


  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final zoom = c.zoomEnhanced;
        final textScale = c.zoomScale;

        return PopScope(
          canPop: _page == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _page = null);
          },
          child: MinarSheetScaffold(
            title: _page == null ? c.strings.settings : _pageTitle(_page!, c),
            zoomScale: textScale,
            zoomEnhanced: zoom,
            leading: _page != null
                ? IconButton(
                    tooltip: c.strings.back,
                    onPressed: () => setState(() => _page = null),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: MinarTheme.textPrimary,
                      size: 22,
                    ),
                  )
                : null,
            onClose: _dismissSheet,
            scrollViewKey: ValueKey(_page),
            respectKeyboardInsets: true,
            headerPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            scrollPadding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 4,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_page == null) ..._buildMenu(c),
                if (_page == _SettingsPage.location)
                  ..._buildLocationPage(context, c),
                if (_page == _SettingsPage.appearance)
                  ..._buildAppearanceLanguageSection(c),
                if (_page == _SettingsPage.notifications)
                  ..._buildNotificationsPage(context, c),
                if (_page == _SettingsPage.widgets)
                  ..._buildWidgetsPage(context, c),
                if (_page == _SettingsPage.appearance)
                  ..._buildAppearanceThemeSection(c),
                if (_page == _SettingsPage.about)
                  ..._buildAboutPage(context, c),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _openUrl(String url) => _updateService.openUrl(url);

  Future<void> _openPlayStoreListing() async {
    final opened = await _openUrl('market://details?id=com.minar.app');
    if (!opened) {
      await _openUrl('https://play.google.com/store/apps/details?id=com.minar.app');
    }
  }
}
