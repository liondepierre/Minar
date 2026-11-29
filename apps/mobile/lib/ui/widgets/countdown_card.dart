import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../models/prayer_schedule.dart';
import '../theme.dart';

class CountdownCard extends StatelessWidget {
  final NextPrayer? nextPrayer;
  final bool useTurkish;
  final bool zoomEnhanced;
  final String? nextPrayerLabel;
  final AppStrings? strings;

  const CountdownCard({
    super.key,
    required this.nextPrayer,
    required this.useTurkish,
    this.zoomEnhanced = false,
    this.nextPrayerLabel,
    this.strings,
  });

  @override
  Widget build(BuildContext context) {
    if (nextPrayer == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            strings?.updatingPrayerTimes ?? 'Updating prayer times...',
            style:
                const TextStyle(color: MinarTheme.textSecondary, fontSize: 14),
          ),
        ),
      );
    }

    final item = nextPrayer!.item;
    final name = item.type.displayName(useTurkish: useTurkish);
    final secondary =
        useTurkish ? item.type.englishName : item.type.turkishName;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: MinarTheme.surfaceSubtle.withOpacity(0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MinarTheme.borderFaint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MinarTheme.goldWarm,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    nextPrayerLabel ??
                        (nextPrayer!.isTomorrowFajr
                            ? (strings?.tomorrowFajr ?? 'Tomorrow Fajr')
                            : (strings?.nextPrayer ?? 'Next Prayer')),
                    style: const TextStyle(
                      color: MinarTheme.sectionHeader,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              Text(
                item.type.arabicName,
                style: TextStyle(
                  color: MinarTheme.goldLight.withOpacity(0.7),
                  fontSize: zoomEnhanced ? 20 : 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          color: MinarTheme.textPrimary,
                          fontSize: zoomEnhanced ? 36 : 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '($secondary)',
                        style: TextStyle(
                          color: MinarTheme.textSecondary,
                          fontSize: zoomEnhanced ? 17 : 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.time,
                  style: TextStyle(
                    color: MinarTheme.goldLight,
                    fontSize: zoomEnhanced ? 30 : 25,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                color: MinarTheme.goldWarm,
                size: zoomEnhanced ? 18 : 14,
              ),
              const SizedBox(width: 6),
              Text(
                nextPrayer!.formatRemaining(strings),
                style: TextStyle(
                  color: MinarTheme.goldWarm,
                  fontSize: zoomEnhanced ? 17 : 13,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Text(
                strings?.remaining ?? 'remaining',
                style: TextStyle(
                  color: MinarTheme.textSecondary,
                  fontSize: zoomEnhanced ? 15 : 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
