part of '../settings_sheet.dart';

extension _SettingsLocationPage on _SettingsSheetState {
  List<Widget> _buildLocationPage(BuildContext context, PrayerController c) {
    return [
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
                                        _updateState(() => _customCityError = null);
                                        if (c.autoLocation) {
                                          await c.setLocationMode('device');
                                        } else {
                                          await c.setLocationMode('device');
                                          await c.setAutoLocation(true);
                                        }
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
                                        _updateState(() => _customCityError = null);
                                        if (c.autoLocation) {
                                          await c.setLocationMode('ip');
                                        } else {
                                          await c.setLocationMode('ip');
                                          await c.setAutoLocation(true);
                                        }
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    _buildLocationModeOption(
                                      label: c.strings.manualCity,
                                      caption: c.strings.pickFromList,
                                      icon: Icons.edit_location_alt_rounded,
                                      selected: !c.autoLocation,
                                      onTap: () async {
                                        final wasAuto = c.autoLocation;
                                        await c.setAutoLocation(false);
                                        if (wasAuto && mounted) {
                                          await _openCitySearch();
                                        }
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

                                // Manual Location Selection (Verified City Card)
                                if (!c.autoLocation) ...[
                                  const SizedBox(height: 8),
                                  _buildVerifiedCityCard(c),
                                  _buildCustomErrorBanner(),
                                ],

                                const SizedBox(height: 18),

                                // Calculation Method
                                Text(
                                  c.strings.calculationMethod,
                                  style: const TextStyle(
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
                                      unawaited(c.updateMethod(selected));
                                    }
                                  },
                                ),
                                if (c.method != CalculationMethod.diyanet) ...[
                                  const SizedBox(height: 14),
                                  Text(
                                    c.strings.asrCalculation,
                                    style: const TextStyle(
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
                                        unawaited(c.updateAsrMadhhab(selected));
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    c.strings.highLatitudeRule,
                                    style: const TextStyle(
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
                                        unawaited(
                                            c.updateHighLatitudeRule(selected));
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
                                        showModalBottomSheet<void>(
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
    ];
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
                ? MinarTheme.goldWarm.withValues(alpha: 0.16)
                : MinarTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? MinarTheme.goldWarm.withValues(alpha: 0.8)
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
                      ? MinarTheme.goldLight.withValues(alpha: 0.8)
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

  Widget _buildVerifiedCityCard(PrayerController c) {
    final s = c.strings;
    final region = c.region;
    final subtitle = (region != null && region.trim().isNotEmpty && region != c.city)
        ? '$region, ${c.country}'
        : c.country;
    final coords = c.hasCoordinates
        ? '${c.latitude!.abs().toStringAsFixed(2)}°${c.latitude! >= 0 ? 'N' : 'S'}, '
            '${c.longitude!.abs().toStringAsFixed(2)}°${c.longitude! >= 0 ? 'E' : 'W'}'
        : null;

    return Material(
      color: MinarTheme.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: MinarTheme.goldWarm.withValues(alpha: 0.35),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _openCitySearch,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                Icons.verified_rounded,
                size: 20,
                color: MinarTheme.goldWarm,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.city,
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
                      coords != null ? '$subtitle • $coords' : subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MinarTheme.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: MinarTheme.goldPill,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: MinarTheme.goldWarm.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 14,
                      color: MinarTheme.goldLight,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      s.changeCity,
                      style: TextStyle(
                        color: MinarTheme.goldLight,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
            onTap: () => _updateState(() => _showOffsets = !_showOffsets),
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

}
