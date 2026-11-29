import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/prayer_schedule.dart';

class ModernNotificationCardRenderer {
  static const double width = 1040;

  static Future<Uint8List?> renderMinimal({
    required PrayerSchedule schedule,
    required NextPrayer? nextPrayer,
    required bool useTurkish,
  }) =>
      _render(
        width,
        176,
        (canvas) => _drawMinimal(canvas, schedule, nextPrayer, useTurkish),
      );

  static Future<Uint8List?> renderExpanded({
    required PrayerSchedule schedule,
    required NextPrayer? nextPrayer,
    required bool useTurkish,
  }) =>
      _render(
        width,
        520,
        (canvas) => _drawExpanded(canvas, schedule, nextPrayer, useTurkish),
      );

  static Future<Uint8List?> _render(
    double width,
    double height,
    void Function(Canvas canvas) draw,
  ) async {
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(
        recorder,
        Rect.fromLTWH(0, 0, width, height),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, width, height),
          const Radius.circular(18),
        ),
        Paint()..color = const Color(0xFF0B1322),
      );
      draw(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(width.toInt(), height.toInt());
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return bytes?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static void _drawMinimal(
    Canvas canvas,
    PrayerSchedule schedule,
    NextPrayer? nextPrayer,
    bool useTurkish,
  ) {
    const padding = 14.0;
    const gap = 8.0;
    const height = 148.0;
    const cellWidth = (width - padding * 2 - gap * 5) / 6;

    for (var i = 0; i < schedule.items.length && i < 6; i++) {
      final item = schedule.items[i];
      final isNext = nextPrayer?.item.type == item.type;
      final rect = Rect.fromLTWH(
        padding + i * (cellWidth + gap),
        14,
        cellWidth,
        height,
      );
      final rrect = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(12),
      );

      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isNext ? const Color(0xFF1B241B) : const Color(0xFF101827),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isNext ? const Color(0xFFE8C582) : const Color(0x1FFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isNext ? 2 : 1,
      );

      _centerText(
        canvas,
        item.type.displayName(useTurkish: useTurkish).toUpperCase(),
        rect.center.dx,
        rect.top + 24,
        TextStyle(
          color: isNext ? const Color(0xFFF4DC9F) : const Color(0xFF93A1B5),
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      );
      _centerText(
        canvas,
        item.time,
        rect.center.dx,
        rect.top + 72,
        TextStyle(
          color: isNext ? Colors.white : const Color(0xFFF3F5F8),
          fontSize: 42,
          fontWeight: isNext ? FontWeight.w900 : FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }
  }

  static void _drawExpanded(
    Canvas canvas,
    PrayerSchedule schedule,
    NextPrayer? nextPrayer,
    bool useTurkish,
  ) {
    final nextName =
        nextPrayer?.item.type.displayName(useTurkish: useTurkish) ?? '';
    final remaining = nextPrayer?.formattedRemaining ?? '';

    canvas.drawLine(
      const Offset(28, 82),
      const Offset(width - 28, 82),
      Paint()
        ..color = const Color(0x20FFFFFF)
        ..strokeWidth = 1,
    );

    _text(
      canvas,
      '${schedule.city}  •  ${schedule.country}',
      const Offset(28, 26),
      const TextStyle(
        color: Color(0xFFE8C582),
        fontSize: 25,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
      ),
    );

    final datePainter = TextPainter(
      text: TextSpan(
        text: schedule.hijriDate.isNotEmpty
            ? schedule.hijriDate
            : schedule.gregorianDate,
        style: const TextStyle(
          color: Color(0xFF93A1B5),
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    datePainter.paint(canvas, Offset(width - 28 - datePainter.width, 29));

    _centerText(
      canvas,
      useTurkish
          ? '${nextName.toUpperCase()} VAKTİNE'
          : 'NEXT  •  ${nextName.toUpperCase()}',
      width / 2,
      112,
      const TextStyle(
        color: Color(0xFFF4DC9F),
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
      ),
    );

    _centerText(
      canvas,
      remaining.isNotEmpty ? remaining : nextPrayer?.item.time ?? '',
      width / 2,
      148,
      const TextStyle(
        color: Colors.white,
        fontSize: 82,
        fontWeight: FontWeight.w900,
        letterSpacing: 0,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );

    const padding = 18.0;
    const gap = 10.0;
    const cellWidth = (width - padding * 2 - gap * 5) / 6;
    const cellHeight = 190.0;

    for (var i = 0; i < schedule.items.length && i < 6; i++) {
      final item = schedule.items[i];
      final isNext = nextPrayer?.item.type == item.type;
      final rect = Rect.fromLTWH(
        padding + i * (cellWidth + gap),
        278,
        cellWidth,
        cellHeight,
      );
      final rrect = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(14),
      );

      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isNext ? const Color(0xFF1A241B) : const Color(0xFF101827),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isNext ? const Color(0xFFE8C582) : const Color(0x1FFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isNext ? 2 : 1,
      );

      _centerText(
        canvas,
        item.type.displayName(useTurkish: useTurkish).toUpperCase(),
        rect.center.dx,
        rect.top + 32,
        TextStyle(
          color: isNext ? const Color(0xFFF4DC9F) : const Color(0xFF93A1B5),
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      );
      _centerText(
        canvas,
        item.time,
        rect.center.dx,
        rect.top + 104,
        TextStyle(
          color: isNext ? Colors.white : const Color(0xFFF3F5F8),
          fontSize: 48,
          fontWeight: isNext ? FontWeight.w900 : FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  static void _centerText(
    Canvas canvas,
    String text,
    double centerX,
    double topY,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(centerX - painter.width / 2, topY));
  }
}
