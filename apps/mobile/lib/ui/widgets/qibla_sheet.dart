import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_strings.dart';
import '../../services/qibla_compass_service.dart';
import '../../state/prayer_controller.dart';
import '../../utils/qibla.dart';
import '../theme.dart';

/// Minimalist offline Qibla compass modal sheet matching Minar's calm aesthetic.
class QiblaSheet extends StatefulWidget {
  final PrayerController controller;
  final QiblaCompassService? compassService;

  const QiblaSheet({
    super.key,
    required this.controller,
    this.compassService,
  });

  @override
  State<QiblaSheet> createState() => _QiblaSheetState();
}

class _QiblaSheetState extends State<QiblaSheet> with WidgetsBindingObserver {
  static const double _alignmentResetDeg = 7.0;
  static const double _tiltTriggerDeg = 40.0;
  static const double _tiltClearDeg = 35.0;

  late final QiblaCompassService _compassService;
  StreamSubscription<CompassReading>? _subscription;

  double? _rawHeading;
  double _unwrappedHeading = 0.0;
  int _accuracy = -1;
  bool _magneticInterference = false;
  bool _isTooTilted = false;
  bool _sensorUnavailable = false;
  bool _wasAligned = false;
  bool _isBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _compassService = widget.compassService ?? QiblaCompassService();
    _startCompassIfEligible();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isBackgrounded = false;
      _startCompassIfEligible();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.inactive) {
      _isBackgrounded = true;
      _stopCompass();
    }
  }

  void _startCompassIfEligible() {
    if (_subscription != null || _isBackgrounded) return;
    final c = widget.controller;
    if (!c.hasCoordinates) return;
    final lat = c.latitude!;
    final lon = c.longitude!;
    if (Qibla.isAtKaaba(lat, lon)) return;

    final bearing = Qibla.tryBearingFrom(lat, lon);
    if (bearing == null) return;

    _subscription = _compassService
        .watchHeading(latitude: lat, longitude: lon)
        .listen((reading) {
      if (!mounted) return;
      if (!reading.isAvailable || reading.heading == null) {
        setState(() {
          _sensorUnavailable = true;
          _rawHeading = null;
          _accuracy = reading.accuracy;
          _magneticInterference = false;
          _isTooTilted = false;
          _wasAligned = false;
        });
        return;
      }

      final heading = Qibla.normalizeDegrees(reading.heading!);
      final isFirstSample = _rawHeading == null;
      final nextUnwrapped = isFirstSample
          ? heading
          : _unwrappedHeading +
              Qibla.shortestAngleDelta(_unwrappedHeading, heading);

      // Hysteresis for tilt hint (trigger > 40°, clear < 35°).
      final nextTooTilted = _isTooTilted
          ? reading.tiltDeg >= _tiltClearDeg
          : reading.tiltDeg > _tiltTriggerDeg;

      final nextInterference = reading.magneticInterference;
      final reliable =
          reading.accuracy != 0 && !nextInterference && !nextTooTilted;

      final absDelta = Qibla.shortestAngleDelta(heading, bearing).abs();
      final nowAligned =
          reliable && absDelta <= Qibla.defaultAlignmentToleranceDeg;
      if (nowAligned && !_wasAligned) {
        _wasAligned = true;
        HapticFeedback.selectionClick();
      } else if (!reliable || absDelta > _alignmentResetDeg) {
        _wasAligned = false;
      }

      setState(() {
        _sensorUnavailable = false;
        _rawHeading = heading;
        _unwrappedHeading = nextUnwrapped;
        _accuracy = reading.accuracy;
        _magneticInterference = nextInterference;
        _isTooTilted = nextTooTilted;
      });
    });
  }

  void _stopCompass() {
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopCompass();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final strings = c.strings;
        final zoom = c.zoomEnhanced;
        final hasCoords = c.hasCoordinates;
        final lat = c.latitude;
        final lon = c.longitude;
        final atKaaba = hasCoords && Qibla.isAtKaaba(lat!, lon!);
        final bearing =
            hasCoords && !atKaaba ? Qibla.tryBearingFrom(lat!, lon!) : null;

        final heading = _rawHeading;
        final readingsReliable = !_sensorUnavailable &&
            heading != null &&
            _accuracy != 0 &&
            !_magneticInterference &&
            !_isTooTilted;
        final aligned = readingsReliable &&
            bearing != null &&
            Qibla.isAligned(heading, bearing);
        final delta = readingsReliable && bearing != null
            ? Qibla.shortestAngleDelta(heading, bearing)
            : null;
        final needsCalibration = !_sensorUnavailable &&
            heading != null &&
            (_accuracy == 0 || _accuracy == 1);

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
                    // Drag handle + header (matches SettingsSheet)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Center(
                            child: Container(
                              width: 52,
                              height: 5,
                              decoration: BoxDecoration(
                                color:
                                    MinarTheme.textSecondary.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  strings.qiblaTitle,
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
                          22,
                          4,
                          22,
                          MediaQuery.of(context).padding.bottom + 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // City subtitle
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 14,
                                  color: MinarTheme.goldWarm,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    '${c.city}, ${c.country}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: MinarTheme.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),

                            if (!hasCoords)
                              _InfoCard(
                                icon: Icons.location_off_rounded,
                                message: strings.qiblaNoLocation,
                              )
                            else if (atKaaba)
                              _InfoCard(
                                icon: Icons.mosque_rounded,
                                message: strings.qiblaAtKaaba,
                                accent: true,
                              )
                            else if (bearing != null) ...[
                              _buildCompassSection(
                                context: context,
                                strings: strings,
                                bearing: bearing,
                                hasLiveHeading: heading != null,
                                readingsReliable: readingsReliable,
                                aligned: aligned,
                                delta: delta,
                                needsCalibration: needsCalibration,
                              ),
                            ],

                            const SizedBox(height: 18),
                            Text(
                              strings.qiblaOfflineNote,
                              style: TextStyle(
                                color:
                                    MinarTheme.textSecondary.withValues(alpha: 0.55),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.3,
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

  Widget _buildCompassSection({
    required BuildContext context,
    required AppStrings strings,
    required double bearing,
    required bool hasLiveHeading,
    required bool readingsReliable,
    required bool aligned,
    required double? delta,
    required bool needsCalibration,
  }) {
    final rounded = Qibla.roundedDegrees(bearing);
    final cardinal = strings.cardinalLabel(Qibla.cardinalKey(bearing));
    final screenWidth = MediaQuery.of(context).size.width;
    final dialSize = (screenWidth - 104).clamp(190.0, 260.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Dial + top alignment caret
        SizedBox(
          width: dialSize,
          height: dialSize + 18,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Fixed top caret showing phone forward axis when sensor is active
              Positioned(
                top: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: aligned
                        ? MinarTheme.goldWarm
                        : (hasLiveHeading
                            ? MinarTheme.textPrimary.withValues(alpha: 0.7)
                            : MinarTheme.textSecondary.withValues(alpha: 0.35)),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                width: dialSize,
                height: dialSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MinarTheme.surfaceSubtle.withValues(alpha: 0.55),
                  border: Border.all(
                    color: aligned
                        ? MinarTheme.goldWarm
                        : MinarTheme.borderFaint,
                    width: aligned ? 2.0 : 1.2,
                  ),
                  boxShadow: aligned
                      ? [
                          BoxShadow(
                            color: MinarTheme.goldWarm.withValues(alpha: 0.22),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    end: hasLiveHeading ? _unwrappedHeading : 0.0,
                  ),
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutCubic,
                  builder: (_, animatedHeading, __) {
                    return CustomPaint(
                      size: Size(dialSize, dialSize),
                      painter: _QiblaDialPainter(
                        dialRotationDeg: -animatedHeading,
                        qiblaBearingDeg: bearing,
                        aligned: aligned,
                        dimmed: hasLiveHeading && !readingsReliable,
                        northLabel: strings.cardinalLabel('N'),
                        eastLabel: strings.cardinalLabel('E'),
                        southLabel: strings.cardinalLabel('S'),
                        westLabel: strings.cardinalLabel('W'),
                        accentColor: MinarTheme.goldWarm,
                        accentLightColor: MinarTheme.goldLight,
                        textPrimaryColor: MinarTheme.textPrimary,
                        textSecondaryColor: MinarTheme.textSecondary,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Numeric bearing + cardinal direction
        Text(
          '$rounded° $cardinal',
          style: TextStyle(
            color: aligned ? MinarTheme.goldLight : MinarTheme.textPrimary,
            fontSize: 30,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.4,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          strings.qiblaFromNorth,
          style: const TextStyle(
            color: MinarTheme.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),

        // Alignment or gentle turn hint
        if (aligned)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: MinarTheme.goldPill,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: MinarTheme.goldWarm.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: MinarTheme.goldWarm,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    strings.qiblaAligned,
                    style: TextStyle(
                      color: MinarTheme.goldLight,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (delta != null)
          Text(
            '${delta >= 0 ? strings.qiblaTurnRight : strings.qiblaTurnLeft} · ${delta.abs().round()}°',
            style: TextStyle(
              color: MinarTheme.textPrimary.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),

        // Single prioritized calm hint pill (never stacks multiple warnings).
        if (_sensorUnavailable) ...[
          const SizedBox(height: 14),
          _HintPill(
            icon: Icons.explore_off_rounded,
            text: strings.qiblaSensorUnavailable,
          ),
        ] else if (_magneticInterference) ...[
          const SizedBox(height: 14),
          _HintPill(
            icon: Icons.warning_amber_rounded,
            text: strings.qiblaInterferenceHint,
            accent: true,
          ),
        ] else if (_isTooTilted) ...[
          const SizedBox(height: 14),
          _HintPill(
            icon: Icons.screen_rotation_alt_rounded,
            text: strings.qiblaFlatHint,
            accent: true,
          ),
        ] else if (needsCalibration) ...[
          const SizedBox(height: 14),
          _FigureEightHint(text: strings.qiblaCalibrateHint),
        ] else if (hasLiveHeading && !aligned) ...[
          const SizedBox(height: 12),
          Text(
            strings.qiblaFlatHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MinarTheme.textSecondary.withValues(alpha: 0.75),
              fontSize: 11.5,
            ),
          ),
        ],
      ],
    );
  }
}

class _HintPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool accent;

  const _HintPill({
    required this.icon,
    required this.text,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final tint = accent ? MinarTheme.goldWarm : MinarTheme.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accent
            ? MinarTheme.goldPill
            : MinarTheme.surfaceSubtle.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent
              ? MinarTheme.goldWarm.withValues(alpha: 0.32)
              : MinarTheme.borderFaint,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tint),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: accent ? MinarTheme.textPrimary : MinarTheme.textSecondary,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FigureEightHint extends StatefulWidget {
  final String text;

  const _FigureEightHint({required this.text});

  @override
  State<_FigureEightHint> createState() => _FigureEightHintState();
}

class _FigureEightHintState extends State<_FigureEightHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: MinarTheme.goldPill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: MinarTheme.goldWarm.withValues(alpha: 0.32),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (_, __) => CustomPaint(
              size: const Size(34, 18),
              painter: _FigureEightPainter(
                progress: _controller.value,
                color: MinarTheme.goldWarm,
                trackColor: MinarTheme.goldWarm.withValues(alpha: 0.25),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              widget.text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MinarTheme.textPrimary,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FigureEightPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  _FigureEightPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = size.width * 0.42;
    final ry = size.height * 0.38;

    final path = Path();
    for (var i = 0; i <= 60; i++) {
      final t = (i / 60) * 2 * math.pi;
      final x = cx + rx * math.sin(t);
      final y = cy + ry * math.sin(2 * t) * 0.5;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = trackColor,
    );

    final t = progress * 2 * math.pi;
    final dot = Offset(
      cx + rx * math.sin(t),
      cy + ry * math.sin(2 * t) * 0.5,
    );
    canvas.drawCircle(dot, 3.0, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _FigureEightPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String message;
  final bool accent;

  const _InfoCard({
    required this.icon,
    required this.message,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: MinarTheme.surfaceSubtle.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent
              ? MinarTheme.goldWarm.withValues(alpha: 0.4)
              : MinarTheme.borderFaint,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 32,
            color: accent ? MinarTheme.goldWarm : MinarTheme.textSecondary,
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: accent ? MinarTheme.textPrimary : MinarTheme.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  final double dialRotationDeg;
  final double qiblaBearingDeg;
  final bool aligned;
  final bool dimmed;
  final String northLabel;
  final String eastLabel;
  final String southLabel;
  final String westLabel;
  final Color accentColor;
  final Color accentLightColor;
  final Color textPrimaryColor;
  final Color textSecondaryColor;

  _QiblaDialPainter({
    required this.dialRotationDeg,
    required this.qiblaBearingDeg,
    required this.aligned,
    this.dimmed = false,
    required this.northLabel,
    required this.eastLabel,
    required this.southLabel,
    required this.westLabel,
    required this.accentColor,
    required this.accentLightColor,
    required this.textPrimaryColor,
    required this.textSecondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(dialRotationDeg * math.pi / 180.0);

    // Subtle inner reference ring (clear of cardinal labels)
    final innerRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = textSecondaryColor.withValues(alpha: 0.14);
    canvas.drawCircle(Offset.zero, radius - 48, innerRingPaint);

    // 72 crisp ticks around the rim
    final tickPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var deg = 0; deg < 360; deg += 5) {
      final isCardinal = deg % 90 == 0;
      final isMajor = deg % 30 == 0;
      final rad = (deg - 90) * math.pi / 180.0;
      final outer = radius - 10;
      final inner = outer - (isCardinal ? 11 : (isMajor ? 7 : 3.5));

      tickPaint
        ..strokeWidth = isCardinal ? 1.8 : (isMajor ? 1.2 : 0.8)
        ..color = isCardinal
            ? (deg == 0 ? accentColor : textPrimaryColor.withValues(alpha: 0.65))
            : textSecondaryColor.withValues(alpha: isMajor ? 0.45 : 0.22);

      canvas.drawLine(
        Offset(math.cos(rad) * inner, math.sin(rad) * inner),
        Offset(math.cos(rad) * outer, math.sin(rad) * outer),
        tickPaint,
      );
    }

    // Cardinal labels kept upright relative to screen
    final cardinals = [
      (0, northLabel, true),
      (90, eastLabel, false),
      (180, southLabel, false),
      (270, westLabel, false),
    ];
    for (final (deg, label, isNorth) in cardinals) {
      final rad = (deg - 90) * math.pi / 180.0;
      final labelRadius = radius - 33;
      final pos = Offset(
        math.cos(rad) * labelRadius,
        math.sin(rad) * labelRadius,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: isNorth
                ? accentColor
                : textSecondaryColor.withValues(alpha: 0.85),
            fontSize: isNorth ? 13 : 11.5,
            fontWeight: isNorth ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(-dialRotationDeg * math.pi / 180.0);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Qibla direction needle + minimal geometric Kaaba marker
    final qiblaRad = (qiblaBearingDeg - 90) * math.pi / 180.0;
    canvas.save();
    canvas.rotate(qiblaRad + math.pi / 2);

    final needleColor = (aligned ? accentLightColor : accentColor)
        .withValues(alpha: dimmed ? 0.38 : 1.0);
    final shaftPaint = Paint()
      ..color = needleColor
      ..strokeWidth = aligned ? 3.2 : 2.6
      ..strokeCap = StrokeCap.round;

    final needleTop = -(radius - 58);
    canvas.drawLine(const Offset(0, 18), Offset(0, needleTop), shaftPaint);

    // Subtle tapered arrowhead touching inner reference ring
    final arrowPath = Path()
      ..moveTo(0, needleTop - 10)
      ..lineTo(-6.5, needleTop + 5)
      ..lineTo(0, needleTop + 1)
      ..lineTo(6.5, needleTop + 5)
      ..close();
    canvas.drawPath(
      arrowPath,
      Paint()..color = needleColor,
    );

    // Minimal Kaaba icon near the outer rim with dark backing for clarity
    final kaabaCenter = Offset(0, -(radius - 19));
    final kaabaBg = Rect.fromCenter(center: kaabaCenter, width: 19, height: 19);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaBg, const Radius.circular(4)),
      Paint()..color = const Color(0xFF0A0D14),
    );
    final kaabaRect = Rect.fromCenter(center: kaabaCenter, width: 15, height: 15);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF0A0D14),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = aligned ? 1.8 : 1.3
        ..color = aligned ? accentLightColor : accentColor,
    );
    // Gold kiswah band
    canvas.drawLine(
      Offset(kaabaRect.left + 1.5, kaabaRect.top + 4.5),
      Offset(kaabaRect.right - 1.5, kaabaRect.top + 4.5),
      Paint()
        ..strokeWidth = 1.8
        ..color = accentColor,
    );

    // Counter-tail subtle dot
    canvas.drawCircle(
      const Offset(0, 18),
      2.5,
      Paint()..color = textSecondaryColor.withValues(alpha: 0.4),
    );

    canvas.restore();

    // Center pivot
    canvas.drawCircle(
      Offset.zero,
      5.5,
      Paint()..color = aligned ? accentLightColor : accentColor,
    );
    canvas.drawCircle(
      Offset.zero,
      2.2,
      Paint()..color = const Color(0xFF0A0D14),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) {
    return oldDelegate.dialRotationDeg != dialRotationDeg ||
        oldDelegate.qiblaBearingDeg != qiblaBearingDeg ||
        oldDelegate.aligned != aligned ||
        oldDelegate.dimmed != dimmed ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.northLabel != northLabel ||
        oldDelegate.eastLabel != eastLabel ||
        oldDelegate.southLabel != southLabel ||
        oldDelegate.westLabel != westLabel;
  }
}
