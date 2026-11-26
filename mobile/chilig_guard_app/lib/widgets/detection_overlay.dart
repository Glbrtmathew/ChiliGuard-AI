import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import '../models/prediction_result.dart';

/// Menggambar bounding box (koordinat ternormalisasi) di atas gambar / preview kamera.
class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({super.key, required this.detections});
  final List<Detection> detections;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _OverlayPainter(detections),
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.detections);
  final List<Detection> detections;

  static const _palette = [
    Color(0xFF00B8A9),
    Color(0xFFF4A300),
    Color(0xFF7E57C2),
    Color(0xFF2F80ED),
    Color(0xFFEC407A),
  ];

  Color _colorFor(Detection d) {
    if (d.isLeaf && d.disease != null) {
      final healthy = d.disease!.assessment != null
          ? d.disease!.assessment == 'healthy'
          : d.disease!.isHealthy;
      return healthy ? AppColors.primary : AppColors.chili;
    }
    return _palette[d.label.hashCode.abs() % _palette.length];
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final d in detections) {
      final color = _colorFor(d);
      final rect = Rect.fromLTRB(
        d.bbox.x1 * size.width,
        d.bbox.y1 * size.height,
        d.bbox.x2 * size.width,
        d.bbox.y2 * size.height,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = color,
      );

      final text = d.isLeaf && d.disease != null
          ? '${d.displayLabel} • ${d.disease!.assessmentLabel ?? d.disease!.displayName} '
              'Risiko ${(d.disease!.diseaseRiskPercentage ?? d.disease!.confidence * 100).toStringAsFixed(0)}%'
          : '${d.displayLabel} ${(d.confidence * 100).toStringAsFixed(0)}%';

      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: size.width * 0.8);

      final labelW = tp.width + 12;
      final labelH = tp.height + 6;
      var top = rect.top - labelH;
      if (top < 0) top = rect.top;
      var left = rect.left;
      if (left + labelW > size.width) left = size.width - labelW;
      if (left < 0) left = 0;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, labelW, labelH),
          const Radius.circular(6),
        ),
        Paint()..color = color,
      );
      tp.paint(canvas, Offset(left + 6, top + 3));
    }
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter old) => old.detections != detections;
}
