import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ilustrasi cabai mengkilap (gradasi + highlight) — dipakai di kartu & ikon.
class ChiliArt extends StatelessWidget {
  const ChiliArt({super.key, this.size = 80, this.angle = 0, this.color = const Color(0xFFFF5A4A)});
  final double size;
  final double angle;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: angle,
        child: CustomPaint(size: Size.square(size), painter: _ChiliPainter(color)),
      );
}

class _ChiliPainter extends CustomPainter {
  _ChiliPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    final body = Path()
      ..moveTo(34, 16)
      ..cubicTo(68, 4, 90, 38, 82, 70)
      ..cubicTo(80, 82, 76, 92, 71, 95)
      ..cubicTo(68, 80, 50, 64, 38, 50)
      ..cubicTo(28, 38, 24, 24, 34, 16)
      ..close();

    canvas.drawShadow(body, color.withValues(alpha: .8), 5, true);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, .35)!,
            color,
            Color.lerp(color, Colors.black, .38)!,
          ],
          stops: const [0, .45, 1],
        ).createShader(const Rect.fromLTWH(20, 0, 70, 100)),
    );

    // highlight kilau
    canvas.drawPath(
      Path()
        ..moveTo(40, 22)
        ..cubicTo(62, 14, 76, 34, 74, 54),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.2
        ..color = Colors.white.withValues(alpha: .38),
    );

    // tangkai + kelopak
    canvas.drawLine(
      const Offset(33, 17),
      const Offset(25, 4),
      Paint()
        ..color = const Color(0xFF2F7D4F)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      const Rect.fromLTWH(24, 10, 20, 12),
      Paint()..color = const Color(0xFF3FA062),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChiliPainter old) => old.color != color;
}

/// Tunas/daun bergradasi — ilustrasi untuk kartu scan.
class SproutArt extends StatelessWidget {
  const SproutArt({super.key, this.size = 90});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _SproutPainter());
}

class _SproutPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    final stem = Path()
      ..moveTo(50, 98)
      ..cubicTo(48, 70, 54, 50, 50, 22);
    canvas.drawPath(
      stem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3FA062),
    );

    void leaf(Offset o, double ang, double len, Color a, Color b) {
      canvas.save();
      canvas.translate(o.dx, o.dy);
      canvas.rotate(ang);
      final w = len * .34;
      final p = Path()
        ..moveTo(0, 0)
        ..cubicTo(len * .2, -w, len * .75, -w, len, 0)
        ..cubicTo(len * .75, w, len * .2, w, 0, 0);
      canvas.drawShadow(p, a, 3, false);
      canvas.drawPath(
        p,
        Paint()..shader = LinearGradient(colors: [a, b]).createShader(Rect.fromLTWH(0, -w, len, w * 2)),
      );
      canvas.drawLine(
        Offset.zero,
        Offset(len * .88, 0),
        Paint()
          ..color = Colors.white.withValues(alpha: .3)
          ..strokeWidth = 1,
      );
      canvas.restore();
    }

    const d = Color(0xFF1F6B3F);
    const l = Color(0xFFC6F135);
    leaf(const Offset(50, 80), -math.pi * .86, 36, d, const Color(0xFF6FC06A));
    leaf(const Offset(50, 66), -math.pi * .14, 38, d, const Color(0xFF8DD161));
    leaf(const Offset(51, 46), -math.pi * .78, 30, d, const Color(0xFFA3DC5C));
    leaf(const Offset(51, 36), -math.pi * .24, 30, d, l);
    leaf(const Offset(50, 24), -math.pi * .5, 22, d, l);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
