import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../models/prayer_schedule.dart';
import '../../utils/kerahat_times.dart';
import '../theme.dart';

class CountdownCard extends StatelessWidget {
  final NextPrayer? nextPrayer;
  final bool useTurkish;
  final bool zoomEnhanced;
  final String? nextPrayerLabel;
  final AppStrings? strings;
  final Duration? activeKerahatRemaining;
  final KerahatWindow? activeKerahatWindow;
  final ValueListenable<DateTime>? clock;
  final VoidCallback? onKerahatTap;

  const CountdownCard({
    super.key,
    required this.nextPrayer,
    required this.useTurkish,
    this.zoomEnhanced = false,
    this.nextPrayerLabel,
    this.strings,
    this.activeKerahatRemaining,
    this.activeKerahatWindow,
    this.clock,
    this.onKerahatTap,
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
    final lang = strings?.code;
    final name = item.type.displayName(useTurkish: useTurkish, language: lang);
    final secondary = useTurkish
        ? item.type.englishName
        : (lang == 'ar' ? item.type.englishName : null);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: MinarTheme.surfaceSubtle.withValues(alpha: 0.55),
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
                  color: MinarTheme.goldLight.withValues(alpha: 0.7),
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
                      if (secondary != null) ...[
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
              if (clock != null)
                ValueListenableBuilder<DateTime>(
                  valueListenable: clock!,
                  builder: (_, now, __) {
                    final diff = nextPrayer!.item.dateTime.difference(now);
                    final remaining = diff.isNegative ? Duration.zero : diff;
                    final live = NextPrayer(
                      item: nextPrayer!.item,
                      remaining: remaining,
                      isTomorrowFajr: nextPrayer!.isTomorrowFajr,
                    );
                    return Text(
                      live.formatRemaining(strings),
                      style: TextStyle(
                        color: MinarTheme.goldWarm,
                        fontSize: zoomEnhanced ? 17 : 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    );
                  },
                )
              else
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
          if (activeKerahatRemaining != null || activeKerahatWindow != null) ...[
            const SizedBox(height: 12),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onKerahatTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: MinarTheme.goldPill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: MinarTheme.goldWarm.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: MinarTheme.goldWarm,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: (clock != null && activeKerahatWindow != null)
                            ? ValueListenableBuilder<DateTime>(
                                valueListenable: clock!,
                                builder: (_, now, __) {
                                  final rem =
                                      activeKerahatWindow!.remainingFrom(now) ??
                                          activeKerahatRemaining ??
                                          Duration.zero;
                                  return Text(
                                    strings?.kerahatActivePill(rem) ??
                                        'Kerahat · ends in ${rem.inMinutes}m',
                                    style: TextStyle(
                                      color: MinarTheme.goldLight,
                                      fontSize: zoomEnhanced ? 13 : 11.5,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  );
                                },
                              )
                            : Text(
                                strings?.kerahatActivePill(
                                        activeKerahatRemaining!) ??
                                    'Kerahat · ends in ${activeKerahatRemaining!.inMinutes}m',
                                style: TextStyle(
                                  color: MinarTheme.goldLight,
                                  fontSize: zoomEnhanced ? 13 : 11.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                      ),
                      if (onKerahatTap != null) ...[
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 14,
                          color: MinarTheme.goldWarm.withValues(alpha: 0.75),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
