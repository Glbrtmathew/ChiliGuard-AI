import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import 'glass.dart';

/// Grafik garis halus berwarna lime (terinspirasi kartu "Photosynthesis activities").
/// [values] 0..100 berurutan dari lama ke baru.
class HealthTrendChart extends StatelessWidget {
  const HealthTrendChart({super.key, required this.values, required this.labels});
  final List<double> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('TREN KESEHATAN', style: AppText.label),
              SizedBox(height: 4),
              Text('Skor tanaman', style: AppText.h2),
            ]),
          ),
          if (values.length >= 2) _Delta(values: values),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 170,
          child: values.length < 2
              ? const Center(
                  child: Text(
                    'Lakukan minimal 2 kali scan daun\nuntuk melihat tren kesehatan.',
                    textAlign: TextAlign.center,
                    style: AppText.body,
                  ),
                )
              : TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1500),
                  curve: Curves.easeOutCubic,
                  builder: (_, p, __) => CustomPaint(
                    size: Size.infinite,
                    painter: _TrendPainter(values, labels, p),
                  ),
                ),
        ),
      ]),
    );
  }
}

class _Delta extends StatelessWidget {
  const _Delta({required this.values});
  final List<double> values;
  @override
  Widget build(BuildContext context) {
    final d = values.last - values[values.length - 2];
    final up = d >= 0;
    final c = up ? AppColors.primary : AppColors.chili;
    return GlassPill(
      color: c,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 15, color: c),
        const SizedBox(width: 5),
        Text('${up ? '+' : ''}${d.toStringAsFixed(0)} poin',
            style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values, this.labels, this.progress);
  final List<double> values;
  final List<String> labels;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, bottom = 22.0, top = 8.0, right = 8.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final n = values.length;

    Offset pt(int i) => Offset(
          left + (n == 1 ? w / 2 : i * w / (n - 1)),
          top + (1 - values[i].clamp(0.0, 100.0) / 100) * h,
        );

    // grid + label sumbu Y
    for (final g in [0, 25, 50, 75, 100]) {
      final y = top + (1 - g / 100) * h;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        Paint()
          ..color = Colors.white.withValues(alpha: g == 0 ? .16 : .06)
          ..strokeWidth = 1,
      );
      final tp = TextPainter(
        text: TextSpan(
            text: '$g%', style: const TextStyle(fontSize: 9.5, color: AppColors.muted)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // kurva halus (cubic dengan kontrol horizontal -> tidak overshoot)
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < n; i++) {
      final a = pt(i - 1), b = pt(i);
      final mx = (a.dx + b.dx) / 2;
      path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }

    // area gradien
    final fill = Path.from(path)
      ..lineTo(pt(n - 1).dx, top + h)
      ..lineTo(pt(0).dx, top + h)
      ..close();
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, left + w * progress + 2, size.height));
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, top),
          Offset(0, top + h),
          [AppColors.primary.withValues(alpha: .28), AppColors.primary.withValues(alpha: 0)],
        ),
    );
    canvas.restore();

    // garis (digambar bertahap)
    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary.withValues(alpha: .28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary,
    );

    // titik + label X
    final step = n <= 7 ? 1 : (n / 7).ceil();
    for (var i = 0; i < n; i++) {
      final shown = progress >= (n == 1 ? 1 : i / (n - 1));
      final p = pt(i);
      final isLast = i == n - 1;

      if (i % step == 0 || isLast) {
        final tp = TextPainter(
          text: TextSpan(
            text: i < labels.length ? labels[i] : '',
            style: TextStyle(
              fontSize: 9.5,
              color: isLast ? AppColors.primary : AppColors.muted,
              fontWeight: isLast ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        var dx = p.dx - tp.width / 2;
        dx = dx.clamp(0.0, size.width - tp.width).toDouble();
        tp.paint(canvas, Offset(dx, size.height - tp.height));
      }
      if (!shown) continue;

      if (isLast) {
        canvas.drawLine(
          Offset(p.dx, p.dy),
          Offset(p.dx, top + h),
          Paint()
            ..color = AppColors.primary.withValues(alpha: .4)
            ..strokeWidth = 1,
        );
        canvas.drawCircle(p, 11, Paint()..color = AppColors.primary.withValues(alpha: .18));
        // gelembung nilai
        final tp = TextPainter(
          text: TextSpan(
            text: values[i].toStringAsFixed(0),
            style: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.onAccent),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final bw = tp.width + 14;
        var bx = p.dx - bw / 2;
        bx = bx.clamp(0.0, size.width - bw).toDouble();
        final by = (p.dy - 34).clamp(0.0, size.height).toDouble();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(bx, by, bw, tp.height + 8), const Radius.circular(20)),
          Paint()..color = AppColors.primary,
        );
        tp.paint(canvas, Offset(bx + 7, by + 4));
      }
      canvas.drawCircle(p, isLast ? 5.5 : 4, Paint()..color = AppColors.primary);
      canvas.drawCircle(
          p, isLast ? 2.2 : 1.6, Paint()..color = AppColors.onAccent);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.progress != progress || old.values != values;
}
