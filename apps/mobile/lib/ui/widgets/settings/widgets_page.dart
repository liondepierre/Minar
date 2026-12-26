part of '../settings_sheet.dart';

extension _SettingsWidgetsPage on _SettingsSheetState {
  List<Widget> _buildWidgetsPage(BuildContext context, PrayerController c) {
    return [
                                Text(
                                  c.strings.widgetSectionStyle,
                                  style: const TextStyle(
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
                                  style: const TextStyle(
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
                                    side: const BorderSide(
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
                                        activeThumbColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetShowHeader,
                                      ),
                                      const Divider(
                                          height: 1,
                                          color: MinarTheme.borderFaint),
                                      SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(c.strings.widgetDualLabels,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        value: c.widgetDualLabels,
                                        activeThumbColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetDualLabels,
                                      ),
                                      const Divider(
                                          height: 1,
                                          color: MinarTheme.borderFaint),
                                      SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(c.strings.widgetArabic,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        value: c.widgetArabic,
                                        activeThumbColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetArabic,
                                      ),
                                      const Divider(
                                          height: 1,
                                          color: MinarTheme.borderFaint),
                                      SwitchListTile.adaptive(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(c.strings.widgetHijri,
                                            style: const TextStyle(
                                                color: MinarTheme.textPrimary,
                                                fontSize: 14)),
                                        value: c.widgetHijri,
                                        activeThumbColor: MinarTheme.goldWarm,
                                        onChanged: c.setWidgetHijri,
                                      ),
                                    ]),
                                  ),
                                ),
    ];
  }
}
