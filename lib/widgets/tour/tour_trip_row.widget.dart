import 'package:flutter/material.dart';

/// The marker on the left of a trip timeline row.
enum TourTripMarker { pickupDone, pickupNext, done, current, upcoming, dropoff }

/// The line under a marker, down to the next row.
enum TourTripLine { solid, dashed, none }

/// One row of the tour timeline during the trip: a marker and line on the left, the
/// [child] on the right. Use [TourTripText] as the child for a title + subtitle row.
class TourTripRow extends StatelessWidget {
  const TourTripRow({
    super.key,
    required this.marker,
    required this.child,
    this.number,
    this.line = TourTripLine.solid,
  });

  final TourTripMarker marker;

  /// Shown in the current and upcoming markers.
  final int? number;
  final TourTripLine line;
  final Widget child;

  static const navy = Color(0xFF030744);
  static const blue = Color(0xFF007BFF);
  static const green = Color(0xFF0B6B37);

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                _marker(),
                if (line != TourTripLine.none)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: line == TourTripLine.solid
                          ? Container(width: 2, color: const Color(0xFF8FB8F0))
                          : const CustomPaint(size: Size(2, double.infinity), painter: _DashedLine()),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: line == TourTripLine.none ? 0 : 12),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _marker() {
    switch (marker) {
      case TourTripMarker.pickupDone:
        return _circle(navy, const Icon(Icons.check_rounded, size: 14, color: Colors.white));
      case TourTripMarker.done:
        return _circle(green, const Icon(Icons.check_rounded, size: 14, color: Colors.white));
      case TourTripMarker.pickupNext:
      case TourTripMarker.current:
        return Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: blue,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0xFFDCEBFF), spreadRadius: 5)],
          ),
          child: marker == TourTripMarker.pickupNext
              ? const Icon(Icons.person_rounded, size: 16, color: Colors.white)
              : Text('${number ?? ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        );
      case TourTripMarker.upcoming:
        return Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: navy, width: 2)),
          child: Text('${number ?? ''}',
              style: const TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w700)),
        );
      case TourTripMarker.dropoff:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: navy, width: 2),
          ),
        );
    }
  }

  Widget _circle(Color color, Widget icon) => Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: icon,
      );
}

/// Title and subtitle of a plain trip timeline row.
class TourTripText extends StatelessWidget {
  const TourTripText({super.key, required this.title, this.subtitle, this.subtitleColor, this.muted = false});

  final String title;
  final String? subtitle;
  final Color? subtitleColor;

  /// Greyed out (stop already done).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: muted ? const Color(0xFF5A5F7D) : TourTripRow.navy,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: TextStyle(
              color: subtitleColor ?? const Color(0xFF5A5F7D),
              fontSize: 13,
              fontWeight: subtitleColor == null ? FontWeight.w400 : FontWeight.w600,
            ),
          ),
        ],
      ],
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
    for (double y = 0; y < size.height; y += 8) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, (y + 4).clamp(0, size.height)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
