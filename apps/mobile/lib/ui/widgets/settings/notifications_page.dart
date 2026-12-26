part of '../settings_sheet.dart';

extension _SettingsNotificationsPage on _SettingsSheetState {
  List<Widget> _buildNotificationsPage(BuildContext context, PrayerController c) {
    return [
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
                                                .withValues(alpha: 0.5)),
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
    ];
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
                unawaited(c.setPrePrayerMinutes(selected));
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

}
