part of '../settings_sheet.dart';

extension _SettingsAppearancePage on _SettingsSheetState {
  List<Widget> _buildAppearanceLanguageSection(PrayerController c) {
    return [
                                Text(
                                  c.strings.language,
                                  style: const TextStyle(
                                      color: MinarTheme.textPrimary,
                                      fontSize: 13),
                                ),
                                const SizedBox(height: 6),
                                _horizontalEdgeFade(
                                  context,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 20,
                                    ),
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
                                  activeThumbColor: MinarTheme.goldWarm,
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
    ];
  }

  List<Widget> _buildAppearanceThemeSection(PrayerController c) {
    return [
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
                                _horizontalEdgeFade(
                                  context,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 20,
                                    ),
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
                                        _buildAppThemeChip(
                                            'Slate', 'slate', c),
                                        const SizedBox(width: 8),
                                        _buildAppThemeChip(
                                            'Deep Teal', 'teal', c),
                                        const SizedBox(width: 8),
                                        _buildAppThemeChip(
                                            'Pixel Dark', 'pixel', c),
                                      ],
                                    ),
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
    ];
  }

  Widget _horizontalEdgeFade(BuildContext context, {required Widget child}) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: isRtl ? Alignment.centerRight : Alignment.centerLeft,
        end: isRtl ? Alignment.centerLeft : Alignment.centerRight,
        stops: const [0.0, 0.88, 1.0],
        colors: const [Colors.white, Colors.white, Colors.transparent],
      ).createShader(bounds),
      child: child,
    );
  }

  Widget _buildLanguageChip(String label, String code, PrayerController c) {
    final isSelected = c.appLanguage == code;
    return GestureDetector(
      onTap: () => c.setAppLanguage(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? MinarTheme.goldWarm.withValues(alpha: 0.14)
              : MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? MinarTheme.goldWarm.withValues(alpha: 0.72)
                : MinarTheme.borderFaint,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color:
                isSelected ? MinarTheme.textPrimary : MinarTheme.textSecondary,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
          color: isSelected
              ? MinarTheme.goldWarm.withValues(alpha: 0.14)
              : MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? MinarTheme.goldWarm.withValues(alpha: 0.72)
                : MinarTheme.borderFaint,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color:
                isSelected ? MinarTheme.textPrimary : MinarTheme.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
    return Builder(
      builder: (context) => _horizontalEdgeFade(
        context,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsetsDirectional.only(end: 20),
          child: Row(
            children: [
              for (final entry in colors.entries) ...[
                _buildAccentDot(entry.value.$1, entry.key, entry.value.$2,
                    selected == entry.key, onChanged),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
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
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.72)
                : MinarTheme.borderFaint,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? MinarTheme.textPrimary
                    : MinarTheme.textSecondary,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

}
