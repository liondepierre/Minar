part of '../settings_sheet.dart';

extension _SettingsAboutPage on _SettingsSheetState {
  List<Widget> _buildAboutPage(BuildContext context, PrayerController c) {
    return [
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
                                              _updateState(() {
                                                _isSyncing = true;
                                                _justSynced = false;
                                              });
                                              await c.clearCache();
                                              if (mounted) {
                                                _updateState(() {
                                                  _isSyncing = false;
                                                  _justSynced = true;
                                                });
                                                Future.delayed(
                                                    const Duration(seconds: 2),
                                                    () {
                                                  if (mounted) {
                                                    _updateState(() =>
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
                                                  .withValues(alpha: 0.5),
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
    ];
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
                        await _updateService.openUrl(uri.toString());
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

}
