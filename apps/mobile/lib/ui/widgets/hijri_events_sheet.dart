import 'package:flutter/material.dart';

import '../../state/prayer_controller.dart';
import '../../utils/hijri_events.dart';
import '../theme.dart';

/// Minimalist offline Hijri events modal sheet matching Minar's design system.
class HijriEventsSheet extends StatelessWidget {
  final PrayerController controller;
  final DateTime? referenceDate;

  const HijriEventsSheet({
    super.key,
    required this.controller,
    this.referenceDate,
  });

  String _formatGregorian(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final strings = c.strings;
        final zoom = c.zoomEnhanced;
        final now = referenceDate ?? DateTime.now();
        final anchorStr = c.schedule?.hijriDate;
        final events = HijriEvents.upcomingEvents(
          today: now,
          anchoredHijriString: anchorStr,
          includeRegional: c.showRegionalHijriEvents,
        );

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(c.zoomScale),
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(
                top: (MediaQuery.of(context).size.height *
                        (zoom ? 0.08 : 0.12))
                    .clamp(64.0, 130.0),
              ),
              child: Material(
                color: MinarTheme.surfaceSolid,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle + header (matches SettingsSheet / QiblaSheet)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Center(
                            child: Container(
                              width: 52,
                              height: 5,
                              decoration: BoxDecoration(
                                color: MinarTheme.textSecondary
                                    .withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  strings.hijriEventsTitle,
                                  style: const TextStyle(
                                    color: MinarTheme.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: strings.dismiss,
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: MinarTheme.textSecondary,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          20,
                          2,
                          20,
                          MediaQuery.of(context).padding.bottom + 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (anchorStr != null && anchorStr.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.nights_stay_outlined,
                                      size: 14,
                                      color: MinarTheme.goldWarm,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        anchorStr,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: MinarTheme.textSecondary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            Container(
                              decoration: BoxDecoration(
                                color: MinarTheme.surfaceSubtle
                                    .withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: MinarTheme.borderFaint),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(events.length, (i) {
                                  final event = events[i];
                                  final isNext = i == 0;
                                  final h = event.hijriDate;
                                  final hijriLabel =
                                      '${h.day} ${strings.hijriMonthName(h.month)} ${h.year}';
                                  final gregLabel = event.isToday
                                      ? _formatGregorian(event.estimatedDateUtc)
                                      : '~${_formatGregorian(event.estimatedDateUtc)}';

                                  return Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 13,
                                        ),
                                        decoration: isNext
                                            ? BoxDecoration(
                                                color: MinarTheme.goldPill,
                                                borderRadius: BorderRadius.vertical(
                                                  top: const Radius.circular(15),
                                                  bottom: i == events.length - 1
                                                      ? const Radius.circular(15)
                                                      : Radius.zero,
                                                ),
                                              )
                                            : null,
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    strings.hijriEventName(
                                                      event.key,
                                                    ),
                                                    style: TextStyle(
                                                      color: isNext
                                                          ? MinarTheme.goldLight
                                                          : MinarTheme
                                                              .textPrimary,
                                                      fontSize: 14.5,
                                                      fontWeight: isNext
                                                          ? FontWeight.w700
                                                          : FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    '$hijriLabel • $gregLabel',
                                                    style: TextStyle(
                                                      color: MinarTheme
                                                          .textSecondary
                                                          .withValues(
                                                        alpha: 0.9,
                                                      ),
                                                      fontSize: 11.5,
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isNext
                                                    ? MinarTheme.goldWarm
                                                        .withValues(alpha: 0.2)
                                                    : MinarTheme.surfaceSolid
                                                        .withValues(alpha: 0.7),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: isNext
                                                      ? MinarTheme.goldWarm
                                                          .withValues(
                                                          alpha: 0.5,
                                                        )
                                                      : MinarTheme.borderFaint,
                                                ),
                                              ),
                                              child: Text(
                                                strings.hijriRelativeDays(
                                                  event.daysAway,
                                                ),
                                                style: TextStyle(
                                                  color: isNext
                                                      ? MinarTheme.goldLight
                                                      : MinarTheme
                                                          .textSecondary,
                                                  fontSize: 11.5,
                                                  fontWeight: isNext
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  fontFeatures: const [
                                                    FontFeature
                                                        .tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (i < events.length - 1)
                                        const Divider(
                                          height: 1,
                                          thickness: 0.6,
                                          indent: 14,
                                          endIndent: 14,
                                          color: MinarTheme.borderFaint,
                                        ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SwitchListTile.adaptive(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              title: Text(
                                strings.hijriIncludeRegionalTitle,
                                style: const TextStyle(
                                  color: MinarTheme.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: Text(
                                strings.hijriIncludeRegionalCaption,
                                style: const TextStyle(
                                  color: MinarTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              value: c.showRegionalHijriEvents,
                              activeThumbColor: MinarTheme.goldWarm,
                              onChanged: (_) =>
                                  c.toggleShowRegionalHijriEvents(),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              strings.hijriEstimatedNote,
                              style: TextStyle(
                                color: MinarTheme.textSecondary
                                    .withValues(alpha: 0.65),
                                fontSize: 11,
                                height: 1.4,
                              ),
                            ),
                          ],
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
}
