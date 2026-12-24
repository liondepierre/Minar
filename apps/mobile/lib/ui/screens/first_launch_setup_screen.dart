import 'package:flutter/material.dart';

import '../../models/calculation_method.dart';
import '../../state/prayer_controller.dart';
import '../theme.dart';
import '../widgets/minar_picker_sheet.dart';

/// Calm, single-screen first-launch setup matching Minar's Midnight & Gold aesthetic.
class FirstLaunchSetupScreen extends StatefulWidget {
  final PrayerController controller;

  const FirstLaunchSetupScreen({super.key, required this.controller});

  @override
  State<FirstLaunchSetupScreen> createState() => _FirstLaunchSetupScreenState();
}

class _FirstLaunchSetupScreenState extends State<FirstLaunchSetupScreen> {
  String _locationChoice = 'ip';
  late CalculationMethod _method;
  late AsrMadhhab _asrMadhhab;
  bool _methodTouched = false;
  bool _notificationsEnabled = true;
  bool _isSubmitting = false;
  String? _manualError;

  final TextEditingController _cityCtrl = TextEditingController();
  final TextEditingController _countryCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _method = widget.controller.method;
    _asrMadhhab = widget.controller.asrMadhhab;
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_locationChoice == 'manual' && _cityCtrl.text.trim().isEmpty) {
      setState(() => _manualError = widget.controller.strings.selectCity);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _manualError = null;
    });

    await widget.controller.completeOnboarding(
      locationChoice: _locationChoice,
      method: _method,
      asrMadhhab: _asrMadhhab,
      enableNotifications: _notificationsEnabled,
      manualCity: _cityCtrl.text.trim(),
      manualCountry: _countryCtrl.text.trim(),
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final s = c.strings;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(gradient: MinarTheme.backgroundGradient),
            child: SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Language strip
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (label, code) in const [
                            ('English', 'en'),
                            ('Türkçe', 'tr'),
                            ('Dansk', 'da'),
                            ('Deutsch', 'de'),
                            ('العربية', 'ar'),
                          ]) ...[
                            _languageChip(label, code, c),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Brand header
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/icon/app_icon.png',
                            width: 48,
                            height: 48,
                            errorBuilder: (_, __, ___) => Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: MinarTheme.surfaceSubtle,
                                borderRadius: BorderRadius.circular(14),
                                border:
                                    Border.all(color: MinarTheme.borderFaint),
                              ),
                              child: Icon(
                                Icons.nightlight_round,
                                color: MinarTheme.goldWarm,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.onboardingTitle,
                                style: const TextStyle(
                                  color: MinarTheme.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.onboardingSubtitle,
                                style: const TextStyle(
                                  color: MinarTheme.textSecondary,
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // 1. Location Mode
                    Text(
                      s.onboardingLocationLabel,
                      style: const TextStyle(
                        color: MinarTheme.sectionHeader,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _locationCard(
                            id: 'ip',
                            icon: Icons.public_rounded,
                            title: s.networkIp,
                            caption: s.zeroPermissions,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _locationCard(
                            id: 'device',
                            icon: Icons.my_location_rounded,
                            title: s.device,
                            caption: s.deviceCaption,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _locationCard(
                            id: 'manual',
                            icon: Icons.location_city_rounded,
                            title: s.manualCity,
                            caption: s.pickFromList,
                          ),
                        ),
                      ],
                    ),

                    if (_locationChoice == 'manual') ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _cityCtrl,
                              style: const TextStyle(
                                color: MinarTheme.textPrimary,
                                fontSize: 13.5,
                              ),
                              decoration: InputDecoration(
                                hintText: s.customCityName,
                                hintStyle: const TextStyle(
                                  color: MinarTheme.textSecondary,
                                  fontSize: 13,
                                ),
                                filled: true,
                                fillColor: MinarTheme.surfaceSubtle,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: MinarTheme.borderFaint),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: MinarTheme.borderFaint),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _countryCtrl,
                              onChanged: (value) {
                                if (!_methodTouched) {
                                  final suggested = CalculationMethod
                                      .recommendedForCountry(value);
                                  if (suggested != _method) {
                                    setState(() => _method = suggested);
                                  }
                                }
                              },
                              style: const TextStyle(
                                color: MinarTheme.textPrimary,
                                fontSize: 13.5,
                              ),
                              decoration: InputDecoration(
                                hintText: s.customCountryName,
                                hintStyle: const TextStyle(
                                  color: MinarTheme.textSecondary,
                                  fontSize: 13,
                                ),
                                filled: true,
                                fillColor: MinarTheme.surfaceSubtle,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: MinarTheme.borderFaint),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: MinarTheme.borderFaint),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_manualError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _manualError!,
                          style: TextStyle(
                            color: MinarTheme.goldWarm,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],

                    const SizedBox(height: 22),

                    // 2. Calculation Method
                    Text(
                      s.calculationMethod,
                      style: const TextStyle(
                        color: MinarTheme.sectionHeader,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    MinarSelectField(
                      label: _method.title,
                      onTap: () async {
                        final selected =
                            await showMinarPickerSheet<CalculationMethod>(
                          context: context,
                          title: s.calculationMethod,
                          selectedValue: _method,
                          options: [
                            for (final m in CalculationMethod.values)
                              MinarPickerOption(value: m, label: m.title),
                          ],
                        );
                        if (selected != null) {
                          setState(() {
                            _method = selected;
                            _methodTouched = true;
                          });
                        }
                      },
                    ),
                    if (_method != CalculationMethod.diyanet) ...[
                      const SizedBox(height: 14),
                      Text(
                        s.asrCalculation,
                        style: const TextStyle(
                          color: MinarTheme.sectionHeader,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final (madhhab, label) in [
                            (AsrMadhhab.standard, s.asrStandardShort),
                            (AsrMadhhab.hanafi, s.asrHanafiShort),
                          ]) ...[
                            Expanded(
                              child: Material(
                                color: _asrMadhhab == madhhab
                                    ? MinarTheme.goldPill
                                    : MinarTheme.surfaceSubtle,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: _asrMadhhab == madhhab
                                        ? MinarTheme.goldWarm
                                            .withValues(alpha: 0.5)
                                        : MinarTheme.borderFaint,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () =>
                                      setState(() => _asrMadhhab = madhhab),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10, horizontal: 12),
                                    child: Center(
                                      child: Text(
                                        label,
                                        style: TextStyle(
                                          color: _asrMadhhab == madhhab
                                              ? MinarTheme.goldLight
                                              : MinarTheme.textSecondary,
                                          fontSize: 13,
                                          fontWeight: _asrMadhhab == madhhab
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (madhhab == AsrMadhhab.standard)
                              const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ],

                    const SizedBox(height: 22),

                    // 3. Prayer Notifications
                    Text(
                      s.onboardingAlertsLabel,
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
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: MinarTheme.borderFaint),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            s.prayerNotifications,
                            style: const TextStyle(
                              color: MinarTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            s.onboardingAlertsCaption,
                            style: const TextStyle(
                              color: MinarTheme.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          value: _notificationsEnabled,
                          activeThumbColor: MinarTheme.goldWarm,
                          onChanged: (val) =>
                              setState(() => _notificationsEnabled = val),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Primary CTA
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MinarTheme.goldWarm,
                          foregroundColor: MinarTheme.midnightBottom,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSubmitting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        MinarTheme.midnightBottom,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    s.onboardingSettingUp,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                s.onboardingStart,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _languageChip(String label, String code, PrayerController c) {
    final selected = c.appLanguage == code;
    return GestureDetector(
      onTap: () => c.setAppLanguage(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? MinarTheme.goldWarm : MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? MinarTheme.goldLight : MinarTheme.borderFaint,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF090E18) : MinarTheme.textPrimary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _locationCard({
    required String id,
    required IconData icon,
    required String title,
    required String caption,
  }) {
    final selected = _locationChoice == id;
    return GestureDetector(
      onTap: () => setState(() {
        _locationChoice = id;
        _manualError = null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? MinarTheme.goldWarm.withValues(alpha: 0.14)
              : MinarTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? MinarTheme.goldWarm : MinarTheme.borderFaint,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? MinarTheme.goldWarm : MinarTheme.textSecondary,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? MinarTheme.goldLight : MinarTheme.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              caption,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MinarTheme.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
