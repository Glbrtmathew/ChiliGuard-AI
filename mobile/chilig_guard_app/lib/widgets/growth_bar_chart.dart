
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import 'glass.dart';

class GrowthBarChart extends StatelessWidget {
  const GrowthBarChart({
    super.key,
    required this.data,
  });

  /// Contoh:
  /// {
  ///   'Seedling': 5,
  ///   'Vegetative': 8,
  ///   'Flowering': 3,
  ///   'Fruiting': 10,
  /// }
  final Map<String, int> data;

  static const List<String> stages = [
    'Seedling',
    'Vegetative',
    'Flowering',
    'Fruiting',
  ];

  static const List<Color> stageColors = [
    Color(0xFF9BE7A5),
    Color(0xFF72D68B),
    Color(0xFFB7ED50),
    Color(0xFFD1F43B),
  ];

  @override
  Widget build(BuildContext context) {
    final values = stages.map((e) => math.max(0, data[e] ?? 0)).toList();
    final total = values.fold<int>(0, (a, b) => a + b);

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DISTRIBUSI PERTUMBUHAN',
                        style: AppText.label),
                    SizedBox(height: 5),
                    Text('Fase tanaman', style: AppText.h2),
                  ],
                ),
              ),
              GlassPill(
                color: AppColors.primary,
                child: Text(
                  '$total deteksi',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          if (total == 0)
            const SizedBox(
              height: 150,
              child: Center(
                child: Text(
                  'Belum ada data fase pertumbuhan.',
                  style: AppText.body,
                ),
              ),
            )
          else
            SizedBox(
              height: 190,
              child: _GrowthBarPainterWidget(
                values: values,
                labels: stages,
                colors: stageColors,
              ),
            ),

          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: List.generate(stages.length, (i) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: stageColors[i],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    stages[i],
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _GrowthBarPainterWidget extends StatelessWidget {
  const _GrowthBarPainterWidget({
    required this.values,
    required this.labels,
    required this.colors,
  });

  final List<int> values;
  final List<String> labels;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, progress, __) {
        return CustomPaint(
          painter: _GrowthBarPainter(
            values: values,
            labels: labels,
            colors: colors,
            progress: progress,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _GrowthBarPainter extends CustomPainter {
  _GrowthBarPainter({
    required this.values,
    required this.labels,
    required this.colors,
    required this.progress,
  });

  final List<int> values;
  final List<String> labels;
  final List<Color> colors;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 25.0;
    const right = 8.0;
    const top = 18.0;
    const bottom = 32.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final maxValue = math.max(
      1,
      values.fold<int>(0, (a, b) => math.max(a, b)),
    );

    for (int i = 0; i <= 4; i++) {
      final y = top + chartHeight * i / 4;

      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.07)
          ..strokeWidth = 1,
      );

      final number = (maxValue * (4 - i) / 4).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$number',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 9,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final slotWidth = chartWidth / values.length;
    final barWidth = math.min(30.0, slotWidth * 0.48);

    for (int i = 0; i < values.length; i++) {
      final x = left + slotWidth * i + slotWidth / 2;
      final barHeight = chartHeight * values[i] / maxValue * progress;
      final rect = Rect.fromLTWH(
        x - barWidth / 2,
        top + chartHeight - barHeight,
        barWidth,
        barHeight,
      );

      final radius = Radius.circular(barWidth / 2);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.inflate(4),
          radius,
        ),
        Paint()
          ..color = colors[i].withValues(alpha: 0.12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()..color = colors[i],
      );

      final valuePainter = TextPainter(
        text: TextSpan(
          text: '${values[i]}',
          style: const TextStyle(
            color: AppColors.onAccent,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      if (barHeight > 18) {
        valuePainter.paint(
          canvas,
          Offset(x - valuePainter.width / 2, rect.top + 4),
        );
      }

      final labelPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 9,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      labelPainter.paint(
        canvas,
        Offset(x - labelPainter.width / 2, size.height - 19),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthBarPainter old) {
    return old.progress != progress ||
        old.values != values;
  }
}
