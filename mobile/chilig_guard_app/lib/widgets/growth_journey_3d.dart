
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import '../models/prediction_result.dart';
import 'glass.dart';

/// Tanaman cabai pseudo-3D: daun/buah bershading gradien, pot silinder,
/// perspektif Matrix4 yang berputar pelan dan bisa digeser dengan jari.
class GrowthJourney3D extends StatefulWidget {
  const GrowthJourney3D({super.key, this.growth, this.compact = false});

  final GrowthSummary? growth;
  final bool compact;

  @override
  State<GrowthJourney3D> createState() => _GrowthJourney3DState();
}

class _GrowthJourney3DState extends State<GrowthJourney3D>
    with TickerProviderStateMixin {
  late final AnimationController _loop =
      AnimationController(
        vsync: this,
        duration: const Duration(seconds: 9),
      )..repeat();

  late final AnimationController _spring =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 650),
      );

  double _dragYaw = 0;
  double _dragPitch = 0;
  double _fromYaw = 0;
  double _fromPitch = 0;

  @override
  void initState() {
    super.initState();

    _spring.addListener(() {
      if (!mounted) return;

      final k = Curves.elasticOut.transform(_spring.value);

      setState(() {
        _dragYaw = _fromYaw * (1 - k);
        _dragPitch = _fromPitch * (1 - k);
      });
    });
  }

  @override
  void dispose() {
    _loop.dispose();
    _spring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stageFrom(widget.growth?.stage);
    final confidence = widget.growth?.stageConfidence;
    final unknown = widget.growth == null || stage == _PlantStage.unknown;
    final h = widget.compact ? 190.0 : 250.0;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'FASE PERTUMBUHAN',
                  style: AppText.label,
                ),
              ),
              if (confidence != null)
                GlassPill(
                  color: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    '${(confidence * 100).toStringAsFixed(0)}% akurat',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              _stageTitle(stage),
              key: ValueKey(stage),
              style: AppText.h1,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Visualisasi berdasarkan hasil deteksi AI',
            style: AppText.body,
          ),
          SizedBox(
            height: h,
            child: GestureDetector(
              onPanUpdate: (d) {
                _spring.stop();

                setState(() {
                  _dragYaw = (_dragYaw + d.delta.dx * .012)
                      .clamp(-1.1, 1.1)
                      .toDouble();

                  _dragPitch = (_dragPitch - d.delta.dy * .008)
                      .clamp(-.35, .35)
                      .toDouble();
                });
              },
              onPanEnd: (_) {
                _fromYaw = _dragYaw;
                _fromPitch = _dragPitch;
                _spring.forward(from: 0);
              },
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: _heightFactor(stage)),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutBack,
                builder: (context, grow, _) => AnimatedBuilder(
                  animation: _loop,
                  builder: (context, _) {
                    final t = _loop.value;
                    final yaw =
                        math.sin(t * math.pi * 2) * .22 + _dragYaw;
                    final pitch = -.06 + _dragPitch;

                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: Size.infinite,
                          painter: _StagePainter(
                            t: t,
                            yaw: yaw,
                          ),
                        ),
                        Transform(
                          alignment: Alignment.bottomCenter,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, .0011)
                            ..rotateX(pitch)
                            ..rotateY(yaw),
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _ChiliPlantPainter(
                              stage: stage,
                              grow: grow,
                              t: t,
                              unknown: unknown,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          Row(
            children: [
              Icon(
                Icons.threed_rotation_rounded,
                size: 14,
                color: AppColors.muted.withValues(alpha: .8),
              ),
              const SizedBox(width: 6),
              const Text(
                'Geser untuk memutar tanaman',
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _StageTimeline(active: stage),
        ],
      ),
    );
  }
}

enum _PlantStage {
  seedling,
  vegetative,
  flowering,
  fruiting,
  unknown,
}

_PlantStage _stageFrom(String? value) {
  final s = (value ?? '').toLowerCase();

  if (s.contains('seedling') || s.contains('bibit')) {
    return _PlantStage.seedling;
  }

  if (s.contains('vegetative') || s.contains('vegetatif')) {
    return _PlantStage.vegetative;
  }

  if (s.contains('flower') || s.contains('bunga')) {
    return _PlantStage.flowering;
  }

  if (s.contains('fruit') || s.contains('buah')) {
    return _PlantStage.fruiting;
  }

  return _PlantStage.unknown;
}

String _stageTitle(_PlantStage stage) => switch (stage) {
      _PlantStage.seedling => 'Fase Bibit',
      _PlantStage.vegetative => 'Fase Vegetatif',
      _PlantStage.flowering => 'Fase Berbunga',
      _PlantStage.fruiting => 'Fase Berbuah',
      _PlantStage.unknown => 'Menunggu hasil deteksi',
    };

double _heightFactor(_PlantStage s) => switch (s) {
      _PlantStage.seedling => .50,
      _PlantStage.vegetative => .78,
      _PlantStage.flowering => .90,
      _PlantStage.fruiting => 1.0,
      _PlantStage.unknown => .72,
    };

// ───────────────────────── Timeline ─────────────────────────

class _StageTimeline extends StatelessWidget {
  const _StageTimeline({required this.active});

  final _PlantStage active;

  @override
  Widget build(BuildContext context) {
    const stages = [
      _PlantStage.seedling,
      _PlantStage.vegetative,
      _PlantStage.flowering,
      _PlantStage.fruiting,
    ];

    const labels = ['Bibit', 'Daun', 'Bunga', 'Buah'];
    final current = stages.indexOf(active);

    return Row(
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOut,
                  height: current == i ? 7 : 5,
                  decoration: BoxDecoration(
                    color: current >= i
                        ? AppColors.primary
                        : Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: current == i
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: .55),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(height: 7),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 300),
                  style: TextStyle(
                    color: current == i
                        ? AppColors.primary
                        : AppColors.muted,
                    fontSize: 10.5,
                    fontWeight: current == i
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                  child: Text(labels[i]),
                ),
              ],
            ),
          ),
          if (i != stages.length - 1)
            const SizedBox(width: 6),
        ],
      ],
    );
  }
}

// ───────────────────────── Panggung ─────────────────────────

class _StagePainter extends CustomPainter {
  _StagePainter({
    required this.t,
    required this.yaw,
  });

  final double t;
  final double yaw;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final base = size.height * .92;

    canvas.drawCircle(
      Offset(cx, size.height * .48),
      size.height * .46,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: .20),
            AppColors.primary.withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(cx, size.height * .48),
            radius: size.height * .46,
          ),
        ),
    );

    for (var i = 0; i < 3; i++) {
      final r = size.width * (.20 + i * .09);

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, base),
          width: r * 2,
          height: r * .42,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: .10 - i * .025),
      );
    }

    for (var i = 0; i < 6; i++) {
      final a = yaw * 1.5 + i * math.pi / 3;
      final r = size.width * .29;

      canvas.drawCircle(
        Offset(
          cx + math.cos(a) * r,
          base + math.sin(a) * r * .21,
        ),
        2,
        Paint()
          ..color = AppColors.primary.withValues(alpha: .5),
      );
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, base - 2),
        width: size.width * .36,
        height: 16,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          8,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _StagePainter old) {
    return old.t != t || old.yaw != yaw;
  }
}

// ───────────────────────── Tanaman ─────────────────────────

class _ChiliPlantPainter extends CustomPainter {
  _ChiliPlantPainter({
    required this.stage,
    required this.grow,
    required this.t,
    required this.unknown,
  });

  final _PlantStage stage;
  final double grow;
  final double t;
  final bool unknown;

  static const _deep = Color(0xFF0F4A2B);
  static const _mid = Color(0xFF2E8B57);
  static const _light = Color(0xFF9BE15D);
  static const _red = Color(0xFFFF4B3C);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / 300,
      size.height / 250,
    );

    canvas.save();

    canvas.translate(
      (size.width - 300 * scale) / 2,
      (size.height - 250 * scale) / 2,
    );

    canvas.scale(scale);

    if (unknown) {
      canvas.saveLayer(
        const Rect.fromLTWH(0, 0, 300, 250),
        Paint()..color = Colors.white.withValues(alpha: .6),
      );
    }

    final sway = math.sin(t * math.pi * 2) * .05;

    const baseY = 196.0;
    final plantH = 150.0 * grow + 20;
    final topY = baseY - plantH;
    final topX = 150 + sway * 150;

    _drawPot(canvas);

    // Batang
    final stem = Path()
      ..moveTo(150, baseY)
      ..cubicTo(
        150 + sway * 60,
        baseY - plantH * .35,
        148 + sway * 110,
        baseY - plantH * .7,
        topX,
        topY,
      );

    canvas.drawPath(
      stem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stage == _PlantStage.seedling ? 5 : 7.5
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [_deep, _mid],
        ).createShader(
          Rect.fromLTWH(120, topY, 60, plantH),
        ),
    );

    // Daun
    final leafCount = switch (stage) {
      _PlantStage.seedling => 4,
      _PlantStage.vegetative => 8,
      _PlantStage.flowering => 10,
      _PlantStage.fruiting => 10,
      _PlantStage.unknown => 7,
    };

    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < leafCount; i++) {
        final back = i.isEven;

        if ((pass == 0) != back) continue;

        final tt = (i + 1) / (leafCount + 1);
        final y = baseY - 8 - tt * (plantH - 6);
        final side = back ? -1.0 : 1.0;
        final x = 150 + sway * 150 * tt;
        final big = stage == _PlantStage.seedling
            ? 30.0
            : 52.0 - tt * 14;
        final len = back ? big * .86 : big;

        _drawLeaf(
          canvas,
          Offset(x, y),
          side,
          len,
          i,
          back,
          sway,
        );
      }
    }

    _drawLeaf(
      canvas,
      Offset(topX, topY + 4),
      -1,
      24,
      11,
      false,
      sway,
    );

    _drawLeaf(
      canvas,
      Offset(topX, topY + 4),
      1,
      24,
      12,
      false,
      sway,
    );

    if (stage == _PlantStage.flowering ||
        stage == _PlantStage.fruiting) {
      _drawFlower(
        canvas,
        Offset(topX - 26, topY + 30),
        1,
      );

      _drawFlower(
        canvas,
        Offset(topX + 30, topY + 52),
        .85,
      );
    }

    if (stage == _PlantStage.fruiting) {
      _drawChili(
        canvas,
        Offset(topX - 36, topY + 62 + sway * 40),
        -1,
        1,
        _red,
        sway,
      );

      _drawChili(
        canvas,
        Offset(topX + 38, topY + 88 + sway * 40),
        1,
        .95,
        _red,
        sway,
      );

      _drawChili(
        canvas,
        Offset(topX - 8, topY + 106 + sway * 40),
        1,
        .85,
        const Color(0xFFFF8A3C),
        sway,
      );

      _drawChili(
        canvas,
        Offset(topX + 22, topY + 40 + sway * 30),
        1,
        .65,
        const Color(0xFF6BC04A),
        sway,
      );
    }

    if (unknown) {
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawPot(Canvas canvas) {
    final pot = Path()
      ..moveTo(104, 190)
      ..lineTo(196, 190)
      ..lineTo(184, 232)
      ..quadraticBezierTo(150, 242, 116, 232)
      ..close();

    canvas.drawPath(
      pot,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF8F4528),
            Color(0xFFE08A5E),
            Color(0xFFC96F48),
            Color(0xFF7F3C22),
          ],
          stops: [0, .38, .62, 1],
        ).createShader(
          const Rect.fromLTWH(104, 190, 92, 50),
        ),
    );

    final rim = RRect.fromRectAndRadius(
      const Rect.fromLTWH(98, 180, 104, 16),
      const Radius.circular(8),
    );

    canvas.drawRRect(
      rim,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFA14F2E),
            Color(0xFFF0A074),
            Color(0xFFB65D3A),
          ],
        ).createShader(
          const Rect.fromLTWH(98, 180, 104, 16),
        ),
    );

    canvas.drawOval(
      const Rect.fromLTWH(106, 181, 88, 12),
      Paint()
        ..shader = const RadialGradient(
          colors: [
            Color(0xFF5A3A28),
            Color(0xFF2E1D14),
          ],
        ).createShader(
          const Rect.fromLTWH(106, 181, 88, 12),
        ),
    );

    canvas.drawLine(
      const Offset(134, 198),
      const Offset(131, 226),
      Paint()
        ..color = Colors.white.withValues(alpha: .22)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  // Perbaikan: sway diterima sebagai parameter.
  void _drawLeaf(
    Canvas canvas,
    Offset origin,
    double side,
    double len,
    int seed,
    bool back,
    double sway,
  ) {
    final tilt = seed.isEven ? .55 : .28;

    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    canvas.rotate(
      side < 0
          ? math.pi + tilt - sway * 2
          : -tilt + sway * 2,
    );

    final w = len * .36;

    final p = Path()
      ..moveTo(0, 0)
      ..cubicTo(
        len * .2,
        -w,
        len * .78,
        -w * .9,
        len,
        0,
      )
      ..cubicTo(
        len * .78,
        w * .9,
        len * .2,
        w,
        0,
        0,
      );

    canvas.drawShadow(
      p,
      Colors.black.withValues(alpha: .6),
      back ? 2 : 4,
      false,
    );

    final rect = Rect.fromLTWH(0, -w, len, w * 2);

    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          colors: [
            back ? _deep : const Color(0xFF1B6B3C),
            back ? const Color(0xFF1F7347) : _mid,
            back ? _mid : _light,
          ],
        ).createShader(rect),
    );

    final half = Path()
      ..moveTo(0, 0)
      ..cubicTo(
        len * .2,
        -w,
        len * .78,
        -w * .9,
        len,
        0,
      )
      ..close();

    canvas.drawPath(
      half,
      Paint()
        ..color = Colors.white.withValues(
          alpha: back ? .05 : .13,
        ),
    );

    final vein = Paint()
      ..color = Colors.white.withValues(alpha: .38)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset.zero,
      Offset(len * .92, 0),
      vein,
    );

    for (var k = 1; k <= 3; k++) {
      final x = len * (.18 + k * .2);

      canvas.drawLine(
        Offset(x, 0),
        Offset(x + len * .12, -w * .5),
        vein..strokeWidth = .7,
      );

      canvas.drawLine(
        Offset(x, 0),
        Offset(x + len * .12, w * .5),
        vein,
      );
    }

    canvas.restore();
  }

  void _drawFlower(Canvas canvas, Offset c, double s) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(s);

    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.rotate(i * math.pi * 2 / 5 + t * .6);

      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-6, -8, 0, -15)
        ..quadraticBezierTo(6, -8, 0, 0);

      canvas.drawPath(
        petal,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -.2),
            colors: [
              Colors.white,
              Color(0xFFE8F5D8),
            ],
          ).createShader(
            const Rect.fromLTWH(-6, -15, 12, 15),
          ),
      );

      canvas.restore();
    }

    canvas.drawCircle(
      Offset.zero,
      3.6,
      Paint()
        ..shader = const RadialGradient(
          colors: [
            Color(0xFFFFE27A),
            Color(0xFFF0A81E),
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset.zero,
            radius: 3.6,
          ),
        ),
    );

    canvas.restore();
  }

  // Perbaikan: sway diterima sebagai parameter.
  void _drawChili(
    Canvas canvas,
    Offset c,
    double dir,
    double s,
    Color color,
    double sway,
  ) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(dir * .22 + sway * dir * 1.6);
    canvas.scale(s * dir, s);

    final fruit = Path()
      ..moveTo(-4, -12)
      ..cubicTo(18, -16, 18, 14, 2, 32)
      ..quadraticBezierTo(-5, 38, -8, 26)
      ..cubicTo(-12, 10, -13, -7, -4, -12)
      ..close();

    canvas.drawShadow(
      fruit,
      color.withValues(alpha: .8),
      5,
      false,
    );

    canvas.drawPath(
      fruit,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, .38)!,
            color,
            Color.lerp(color, Colors.black, .42)!,
          ],
          stops: const [0, .45, 1],
        ).createShader(
          const Rect.fromLTWH(-13, -16, 32, 54),
        ),
    );

    canvas.drawPath(
      Path()
        ..moveTo(-1, -7)
        ..cubicTo(9, -9, 12, 3, 8, 12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: .5),
    );

    canvas.drawLine(
      const Offset(-4, -12),
      const Offset(-8, -21),
      Paint()
        ..color = _deep
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawOval(
      const Rect.fromLTWH(-12, -16, 14, 7),
      Paint()..color = _mid,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChiliPlantPainter old) {
    return old.stage != stage ||
        old.grow != grow ||
        old.t != t ||
        old.unknown != unknown;
  }
}
