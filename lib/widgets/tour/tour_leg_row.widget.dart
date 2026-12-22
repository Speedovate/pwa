import 'package:flutter/material.dart';
import 'package:pwa/models/tour_route.model.dart';

/// The dashed line between two timeline stops, with "58 min · 55.8 km" beside it.
/// Without [minutes] (route still loading) only the line shows.
class TourLegRow extends StatelessWidget {
  const TourLegRow({super.key, this.minutes, this.km});

  final int? minutes;
  final double? km;

  /// Same as the marker width in [TourStopRow] / [TourStopCard], so the line sits under the dots.
  static const railWidth = 32.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          const SizedBox(
            width: railWidth,
            child: CustomPaint(painter: _DashedLine(), child: SizedBox.expand()),
          ),
          const SizedBox(width: 12),
          if (minutes != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFF2F5FB), borderRadius: BorderRadius.circular(999)),
              child: Text(
                '${tourDuration(minutes!)} · ${(km ?? 0).toStringAsFixed(1)} km',
                style: const TextStyle(color: Color(0xFF5A5F7D), fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashedLine extends CustomPainter {
  const _DashedLine();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB8C2D9)
      ..strokeWidth = 2;
    final x = size.width / 2;
    for (double y = 0; y < size.height; y += 8) {
      canvas.drawLine(Offset(x, y), Offset(x, (y + 4).clamp(0, size.height)), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLine oldDelegate) => false;
}
