import 'dart:io';

import 'package:flutter/services.dart';

import '../models/calculation_method.dart';
import '../models/prayer_type.dart';

class SystemHealthSnapshot {
  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;
  final bool batteryOptimizationIgnored;
  final bool backgroundRefreshScheduled;
  final DateTime? lastBackgroundRefresh;
  final int? sdkInt;
  final String? osVersion;
  final String? deviceModel;
  final bool isPlayStore;
  final bool isSupportedPlatform;

  const SystemHealthSnapshot({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
    required this.batteryOptimizationIgnored,
    required this.backgroundRefreshScheduled,
    this.lastBackgroundRefresh,
    this.sdkInt,
    this.osVersion,
    this.deviceModel,
    this.isPlayStore = false,
    this.isSupportedPlatform = true,
  });

  const SystemHealthSnapshot.unsupported()
      : notificationsEnabled = true,
        exactAlarmsAllowed = true,
        batteryOptimizationIgnored = true,
        backgroundRefreshScheduled = false,
        lastBackgroundRefresh = null,
        sdkInt = null,
        osVersion = null,
        deviceModel = null,
        isPlayStore = false,
        isSupportedPlatform = false;
}

class SystemHealthService {
  static const MethodChannel _channel = MethodChannel('com.minar.app/system');

  Future<SystemHealthSnapshot> checkHealth() async {
    if (!Platform.isAndroid) {
      return const SystemHealthSnapshot.unsupported();
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getSystemHealth',
      );
      if (raw == null) return const SystemHealthSnapshot.unsupported();

      final lastMs = (raw['lastBackgroundRefreshMs'] as num?)?.toInt() ?? 0;
      final manufacturer = (raw['manufacturer'] as String?)?.trim() ?? '';
      final model = (raw['model'] as String?)?.trim() ?? '';
      final combinedModel = [
        if (manufacturer.isNotEmpty) manufacturer,
        if (model.isNotEmpty &&
            !model.toLowerCase().startsWith(manufacturer.toLowerCase()))
          model,
      ].join(' ');

      return SystemHealthSnapshot(
        notificationsEnabled: raw['notificationsEnabled'] as bool? ?? true,
        exactAlarmsAllowed: raw['exactAlarmsAllowed'] as bool? ?? true,
        batteryOptimizationIgnored:
            raw['batteryOptimizationIgnored'] as bool? ?? true,
        backgroundRefreshScheduled:
            raw['backgroundRefreshScheduled'] as bool? ?? false,
        lastBackgroundRefresh: lastMs > 0
            ? DateTime.fromMillisecondsSinceEpoch(lastMs)
            : null,
        sdkInt: (raw['sdkInt'] as num?)?.toInt(),
        osVersion: (raw['androidRelease'] as String?)?.trim(),
        deviceModel: combinedModel.isNotEmpty ? combinedModel : null,
        isPlayStore: raw['isPlayStore'] as bool? ?? false,
        isSupportedPlatform: true,
      );
    } catch (_) {
      return const SystemHealthSnapshot.unsupported();
    }
  }

  Future<void> openNotificationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  Future<void> openExactAlarmSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } catch (_) {}
  }

  Future<void> openBatterySettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openBatterySettings');
    } catch (_) {}
  }

  Future<void> scheduleBackgroundRefresh() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('scheduleBackgroundRefresh');
    } catch (_) {}
  }

  /// Builds a privacy-safe diagnostic report with zero location or personal data.
  static String buildDiagnosticsReport({
    required String appVersion,
    required int appBuild,
    required CalculationMethod method,
    required String locationMode,
    required bool autoLocation,
    required String appLanguage,
    required bool notificationsEnabled,
    required Map<PrayerType, bool> prayerAlerts,
    required int prePrayerMinutes,
    required bool pinnedNotificationEnabled,
    required String pinnedNotificationStyle,
    required int cachedDaysRemaining,
    required SystemHealthSnapshot health,
  }) {
    final enabledNames = PrayerType.values
        .where((t) => prayerAlerts[t] ?? false)
        .map((t) => t.englishName)
        .join(', ');
    final locationType = autoLocation ? 'auto ($locationMode)' : 'manual';
    final dist = health.isPlayStore ? 'Google Play' : 'Direct / Open Source';
    final osLine = health.isSupportedPlatform
        ? 'Android ${health.osVersion ?? '?'} (SDK ${health.sdkInt ?? '?'})'
        : Platform.operatingSystem;
    final lastBg = health.lastBackgroundRefresh != null
        ? health.lastBackgroundRefresh!.toUtc().toIso8601String()
        : 'none yet';

    final lines = <String>[
      'Minar Diagnostics (privacy-safe — no location or personal data)',
      '---------------------------------------------------------------',
      'App: $appVersion (build $appBuild) · $dist',
      'OS: $osLine${health.deviceModel != null ? ' · ${health.deviceModel}' : ''}',
      'Language: $appLanguage',
      'Calculation method: ${method.title} (id=${method.id})',
      'Location mode: $locationType',
      'Cached schedule: $cachedDaysRemaining day(s) remaining',
      'Prayer alerts: ${notificationsEnabled ? 'ON' : 'OFF'} [${enabledNames.isEmpty ? 'none' : enabledNames}]',
      'Pre-prayer reminder: ${prePrayerMinutes > 0 ? '${prePrayerMinutes}m before' : 'OFF'}',
      'Pinned notification: ${pinnedNotificationEnabled ? 'ON ($pinnedNotificationStyle)' : 'OFF'}',
      if (health.isSupportedPlatform) ...[
        'Health · Notifications permission: ${health.notificationsEnabled ? 'OK' : 'DENIED'}',
        'Health · Exact alarms: ${health.exactAlarmsAllowed ? 'OK' : 'RESTRICTED'}',
        'Health · Battery optimization: ${health.batteryOptimizationIgnored ? 'UNRESTRICTED' : 'RESTRICTED'}',
        'Health · Background refresh: ${health.backgroundRefreshScheduled ? 'SCHEDULED' : 'NOT SCHEDULED'} (last: $lastBg)',
      ],
    ];
    return lines.join('\n');
  }
}
