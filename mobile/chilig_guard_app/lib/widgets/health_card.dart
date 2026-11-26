import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import '../models/prediction_result.dart';
import 'glass.dart';

class HealthCard extends StatelessWidget {
  const HealthCard({super.key, required this.health});

  final HealthSummary? health;

  @override
  Widget build(BuildContext context) {
    final h = health;
    final status = h?.status ?? 'unknown';
    final color = AppColors.forStatus(status);
    final score = ((h?.score ?? 0).clamp(0, 100)) / 100.0;
    final disease = h?.primaryDisease;
    final isUnknown = h == null || status == 'unknown' || h.score == null;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withValues(alpha: .3)),
              ),
              child: Icon(Icons.eco_rounded, color: color, size: 21),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('KESEHATAN DAUN', style: AppText.label),
                SizedBox(height: 3),
                Text('Ringkasan kondisi', style: AppText.title),
              ]),
            ),
            GlassPill(
              color: color,
              child: Text(
                h?.statusLabel ?? 'Belum dianalisis',
                style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
            ),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            SizedBox(
              width: 104,
              height: 104,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: isUnknown ? 0 : score),
                duration: const Duration(milliseconds: 1300),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => CustomPaint(
                  painter: _RingPainter(v, color, isUnknown),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        isUnknown ? '—' : '${(v * 100).round()}',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -1,
                          color: isUnknown ? AppColors.muted : AppColors.text,
                        ),
                      ),
                      Text(isUnknown ? 'skor' : 'dari 100',
                          style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  isUnknown
                      ? 'Belum ada diagnosis'
                      : (status == 'healthy'
                          ? 'Sehat'
                          : (disease?.displayName ?? h.statusLabel)),
                  style: AppText.h2,
                ),
                const SizedBox(height: 6),
                Text(
                  isUnknown
                      ? 'Ambil foto close-up daun saat Full Scan untuk memeriksa kondisi kesehatan.'
                      : 'Skor kesehatan berbasis probabilitas: ${h.score}/100. Rata-rata probabilitas penyakit ${h.diseaseRiskPercentage?.toStringAsFixed(1) ?? '—'}% (ambang aplikasi ${h.thresholdPercentage}%). ${h.healthyCount} daun berstatus sehat dan ${h.affectedCount} daun terindikasi dari ${h.analyzedCount} daun dianalisis. Bukan diagnosis lapangan.',
                  style: AppText.body,
                ),
              ]),
            ),
          ]),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.unknown);

  final double value;
  final Color color;
  final bool unknown;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = Colors.white.withValues(alpha: .08),
    );
    // tick halus
    for (var i = 0; i < 40; i++) {
      final a = i * math.pi * 2 / 40;
      final p1 = center + Offset(math.cos(a), math.sin(a)) * (radius - 14);
      final p2 = center + Offset(math.cos(a), math.sin(a)) * (radius - 18);
      canvas.drawLine(p1, p2,
          Paint()..color = Colors.white.withValues(alpha: .10)..strokeWidth = 1);
    }

    if (!unknown && value > 0) {
      final sweep = 2 * math.pi * value.clamp(0.0, 1.0);
      // glow
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            startAngle: -math.pi / 2,
            endAngle: -math.pi / 2 + math.pi * 2,
            colors: [color.withValues(alpha: .55), color],
            transform: const GradientRotation(0),
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.color != color || old.unknown != unknown;
}
