part of '../settings_sheet.dart';

extension _SettingsLocationPage on _SettingsSheetState {
  List<Widget> _buildLocationPage(BuildContext context, PrayerController c) {
    final isDevice = c.autoLocation && c.locationMode == 'device';
    final isNetwork = c.autoLocation && c.locationMode != 'device';
    final isManual = !c.autoLocation;
    final modeHint = isDevice
        ? c.strings.locationModeDeviceHint
        : isNetwork
            ? c.strings.locationModeNetworkHint
            : c.strings.locationModeManualHint;

    return [
      // Unified 3-segment Location Mode Control (Device | Network | Manual)
      Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: MinarTheme.borderFaint),
        ),
        child: Row(
          children: [
            _buildLocationSegment(
              label: c.strings.device,
              icon: Icons.my_location_rounded,
              selected: isDevice,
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
            const SizedBox(width: 3),
            _buildLocationSegment(
              label: c.strings.locationModeNetwork,
              icon: Icons.wifi_rounded,
              selected: isNetwork,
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
            const SizedBox(width: 3),
            _buildLocationSegment(
              label: c.strings.locationModeManual,
              icon: Icons.search_rounded,
              selected: isManual,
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
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          modeHint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: MinarTheme.textSecondary,
            fontSize: 11.5,
          ),
        ),
      ),
      const SizedBox(height: 12),

      // Calm Selected Location Row (neutral surface matching rows below)
      _buildVerifiedCityCard(c, isManual: isManual),
      if (isManual) _buildCustomErrorBanner(),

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

  Widget _buildLocationSegment({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final zoom = widget.controller.zoomEnhanced;
    return Expanded(
      child: Material(
        color: selected
            ? MinarTheme.goldWarm.withValues(alpha: 0.14)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(
            color: selected
                ? MinarTheme.goldWarm.withValues(alpha: 0.72)
                : Colors.transparent,
            width: 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: zoom ? 40 : 36),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 14,
                    color: selected
                        ? MinarTheme.goldWarm
                        : MinarTheme.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: selected
                          ? MinarTheme.textPrimary
                          : MinarTheme.textSecondary,
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerifiedCityCard(PrayerController c, {required bool isManual}) {
    final s = c.strings;
    final region = c.region;
    final subtitle =
        (region != null && region.trim().isNotEmpty && region != c.city)
            ? '$region, ${c.country}'
            : c.country;

    return Material(
      color: MinarTheme.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: MinarTheme.borderFaint),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isManual ? _openCitySearch : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 19,
                color: MinarTheme.textSecondary,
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
                      subtitle,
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
              if (isManual) ...[
                const SizedBox(width: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s.changeCity,
                      style: const TextStyle(
                        color: MinarTheme.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: MinarTheme.textSecondary,
                    ),
                  ],
                ),
              ],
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
