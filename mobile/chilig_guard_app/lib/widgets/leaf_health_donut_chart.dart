
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import 'glass.dart';

class LeafHealthDonutChart extends StatelessWidget {
  const LeafHealthDonutChart({
    super.key,
    required this.healthy,
    required this.affected,
    required this.uncertain,
  });

  final int healthy;
  final int affected;
  final int uncertain;

  static const Color healthyColor = Color(0xFFB7ED50);
  static const Color affectedColor = Color(0xFFFF6B55);
  static const Color uncertainColor = Color(0xFFFFC857);

  @override
  Widget build(BuildContext context) {
    final h = math.max(0, healthy);
    final a = math.max(0, affected);
    final u = math.max(0, uncertain);
    final total = h + a + u;

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KOMPOSISI KESEHATAN DAUN',
            style: AppText.label,
          ),
          const SizedBox(height: 5),
          const Text(
            'Hasil klasifikasi AI',
            style: AppText.h2,
          ),
          const SizedBox(height: 22),

          if (total == 0)
            const SizedBox(
              height: 190,
              child: Center(
                child: Text(
                  'Belum ada hasil klasifikasi daun.',
                  style: AppText.body,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: SizedBox(
                    height: 180,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1200),
                      curve: Curves.easeOutCubic,
                      builder: (_, progress, __) {
                        return CustomPaint(
                          painter: _LeafDonutPainter(
                            healthy: h,
                            affected: a,
                            uncertain: u,
                            progress: progress,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$total',
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 29,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text(
                                  'Daun',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LegendItem(
                        color: healthyColor,
                        label: 'Healthy',
                        value: h,
                        total: total,
                      ),
                      const SizedBox(height: 18),
                      _LegendItem(
                        color: affectedColor,
                        label: 'Affected',
                        value: a,
                        total: total,
                      ),
                      const SizedBox(height: 18),
                      _LegendItem(
                        color: uncertainColor,
                        label: 'Uncertain',
                        value: u,
                        total: total,
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.value,
    required this.total,
  });

  final Color color;
  final String label;
  final int value;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percentage =
        total == 0 ? 0.0 : value / total * 100;

    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 7,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$value daun • ${percentage.toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeafDonutPainter extends CustomPainter {
  _LeafDonutPainter({
    required this.healthy,
    required this.affected,
    required this.uncertain,
    required this.progress,
  });

  final int healthy;
  final int affected;
  final int uncertain;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final total = healthy + affected + uncertain;
    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.40;
    final strokeWidth = radius * 0.25;

    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    // Lingkaran dasar
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = Colors.white.withValues(alpha: 0.07),
    );

    final segments = [
      (healthy, LeafHealthDonutChart.healthyColor),
      (affected, LeafHealthDonutChart.affectedColor),
      (uncertain, LeafHealthDonutChart.uncertainColor),
    ];

    double startAngle = -math.pi / 2;

    for (final segment in segments) {
      final value = segment.$1;
      final color = segment.$2;

      if (value <= 0) continue;

      final sweepAngle =
          (value / total) * math.pi * 2 * progress;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = color;

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      // Efek glow
      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 5
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.12)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            7,
          ),
      );

      startAngle += (value / total) * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(covariant _LeafDonutPainter old) {
    return old.healthy != healthy ||
        old.affected != affected ||
        old.uncertain != uncertain ||
        old.progress != progress;
  }
}
