import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';

/// Latar belakang aplikasi: gradasi hutan gelap + rumpun daun berlapis
/// (lapisan belakang di-blur = depth of field) + partikel cahaya.
/// Seluruhnya digambar dengan Canvas, tanpa aset tambahan.
class AppBackdrop extends StatefulWidget {
  const AppBackdrop({super.key, this.child});
  final Widget? child;

  @override
  State<AppBackdrop> createState() => _AppBackdropState();
}

class _AppBackdropState extends State<AppBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 16))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF123524), Color(0xFF0A1D13), Color(0xFF06130D)],
            ),
          ),
        ),
        // Sorot lime lembut di kanan atas
        Positioned(
          top: -120,
          right: -100,
          child: Container(
            width: 340,
            height: 340,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.primary.withValues(alpha: .16),
                AppColors.primary.withValues(alpha: 0),
              ]),
            ),
          ),
        ),
        // Daun belakang: statis + blur
        RepaintBoundary(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: const CustomPaint(
              size: Size.infinite,
              painter: _FoliagePainter(t: 0, front: false),
            ),
          ),
        ),
        // Daun depan: bergoyang pelan
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(
              size: Size.infinite,
              painter: _FoliagePainter(t: _c.value, front: true),
            ),
          ),
        ),
        // Peredam agar teks tetap terbaca di tengah layar
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -.1),
              radius: 1.05,
              colors: [Color(0xE606130D), Color(0x4006130D)],
              stops: [.38, 1],
            ),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _Cluster {
  const _Cluster(this.ax, this.ay, this.angle, this.spread, this.count, this.minLen, this.maxLen);
  final double ax, ay; // anchor (fraksi layar)
  final double angle, spread; // arah & sebaran (radian)
  final int count;
  final double minLen, maxLen; // fraksi sisi terpendek
}

class _FoliagePainter extends CustomPainter {
  const _FoliagePainter({required this.t, required this.front});
  final double t;
  final bool front;

  static const _clusters = [
    _Cluster(1.04, -0.03, math.pi * .76, 1.0, 15, .30, .78), // kanan atas
    _Cluster(-0.05, 1.03, -math.pi * .26, 1.0, 15, .30, .74), // kiri bawah
    _Cluster(-0.07, .40, 0.05, .75, 9, .22, .42), // kiri tengah
    _Cluster(1.07, .74, math.pi * .96, .65, 8, .20, .38), // kanan bawah
  ];

  Path _leaf(double len, double w) => Path()
    ..moveTo(0, 0)
    ..cubicTo(len * .22, -w, len * .72, -w * .95, len, 0)
    ..cubicTo(len * .72, w * .95, len * .22, w, 0, 0);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rnd = math.Random(front ? 21 : 7);

    for (final c in _clusters) {
      final n = front ? (c.count * .75).round() : c.count;
      for (var i = 0; i < n; i++) {
        final a = c.angle + (rnd.nextDouble() - .5) * c.spread * 2;
        final len = s * (c.minLen + rnd.nextDouble() * (c.maxLen - c.minLen)) * (front ? .8 : 1);
        final w = len * (.16 + rnd.nextDouble() * .1);
        final phase = rnd.nextDouble() * math.pi * 2;
        final sway = front ? math.sin(t * math.pi * 2 + phase) * .035 : 0.0;
        final tone = rnd.nextDouble();

        canvas.save();
        canvas.translate(c.ax * size.width, c.ay * size.height);
        canvas.rotate(a + sway);
        final path = _leaf(len, w);
        final rect = Rect.fromLTWH(0, -w, len, w * 2);
        final alpha = front ? .88 : .62;
        canvas.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(colors: [
              Color.lerp(const Color(0xFF0B2E1B), const Color(0xFF14452A), tone)!
                  .withValues(alpha: alpha),
              Color.lerp(const Color(0xFF2B7A48), const Color(0xFF4FA05B), tone)!
                  .withValues(alpha: alpha),
              Color.lerp(const Color(0xFF8FCB5A), const Color(0xFFC6F135), tone)!
                  .withValues(alpha: front ? .85 : .5),
            ]).createShader(rect),
        );
        if (front) {
          // tulang daun
          canvas.drawLine(
            Offset.zero,
            Offset(len * .9, 0),
            Paint()
              ..color = Colors.white.withValues(alpha: .13)
              ..strokeWidth = 1
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.restore();
      }
    }

    if (front) {
      // Partikel cahaya (fireflies)
      final pr = math.Random(3);
      for (var i = 0; i < 16; i++) {
        final bx = pr.nextDouble() * size.width;
        final by = pr.nextDouble() * size.height;
        final speed = .3 + pr.nextDouble() * .7;
        final ph = pr.nextDouble();
        final x = bx + math.sin((t * speed + ph) * math.pi * 2) * 16;
        final y = (by - t * size.height * .12 * speed) % size.height;
        final tw = (math.sin((t * 3 + ph) * math.pi * 2) + 1) / 2;
        final r = 1.2 + pr.nextDouble() * 2;
        canvas.drawCircle(
          Offset(x, y),
          r * 3,
          Paint()
            ..color = AppColors.primary.withValues(alpha: .06 + tw * .08)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()..color = AppColors.lime.withValues(alpha: .25 + tw * .5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FoliagePainter old) => old.t != t || old.front != front;
}
