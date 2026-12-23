import 'package:flutter/material.dart';

import '../../state/prayer_controller.dart';
import '../../utils/kerahat_times.dart';
import '../theme.dart';

/// Compact modal bottom sheet displaying today's calculated Kerahat windows.
class KerahatSheet extends StatelessWidget {
  final PrayerController controller;
  final DateTime? referenceTime;

  const KerahatSheet({
    super.key,
    required this.controller,
    this.referenceTime,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final strings = c.strings;
        final zoom = c.zoomEnhanced;
        final now = referenceTime ?? DateTime.now();
        final windows = KerahatTimes.windowsFor(c.schedule);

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
                    // Drag handle + header (matches QiblaSheet / HijriEventsSheet)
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
                                  strings.kerahatSheetTitle,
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
                          4,
                          20,
                          MediaQuery.of(context).padding.bottom + 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (windows.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: MinarTheme.surfaceSubtle
                                      .withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(16),
                                  border:
                                      Border.all(color: MinarTheme.borderFaint),
                                ),
                                child: Text(
                                  strings.kerahatNoWindows,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: MinarTheme.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                            else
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
                                  children: List.generate(windows.length, (i) {
                                    final window = windows[i];
                                    final isActive = window.isActiveAt(now);
                                    final range =
                                        '${KerahatTimes.formatTime(window.start)} – ${KerahatTimes.formatTime(window.end)}';

                                    return Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 14,
                                          ),
                                          decoration: isActive
                                              ? BoxDecoration(
                                                  color: MinarTheme.goldPill,
                                                  borderRadius:
                                                      BorderRadius.vertical(
                                                    top: i == 0
                                                        ? const Radius.circular(
                                                            15)
                                                        : Radius.zero,
                                                    bottom:
                                                        i == windows.length - 1
                                                            ? const Radius
                                                                .circular(15)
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
                                                      strings
                                                          .kerahatWindowLabel(
                                                        window.type,
                                                      ),
                                                      style: TextStyle(
                                                        color: isActive
                                                            ? MinarTheme
                                                                .goldLight
                                                            : MinarTheme
                                                                .textPrimary,
                                                        fontSize: 14.5,
                                                        fontWeight: isActive
                                                            ? FontWeight.w700
                                                            : FontWeight.w600,
                                                      ),
                                                    ),
                                                    if (isActive) ...[
                                                      const SizedBox(height: 3),
                                                      Text(
                                                        strings
                                                            .kerahatActiveNow,
                                                        style: TextStyle(
                                                          color: MinarTheme
                                                              .goldWarm,
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                range,
                                                style: TextStyle(
                                                  color: isActive
                                                      ? MinarTheme.goldLight
                                                      : MinarTheme
                                                          .textSecondary,
                                                  fontSize: 13.5,
                                                  fontWeight: isActive
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  fontFeatures: const [
                                                    FontFeature
                                                        .tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (i < windows.length - 1)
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
                            const SizedBox(height: 14),
                            Text(
                              strings.kerahatFootnote,
                              style: TextStyle(
                                color: MinarTheme.textSecondary
                                    .withValues(alpha: 0.72),
                                fontSize: 11.5,
                                height: 1.45,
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
