import 'package:flutter/material.dart';

/// A plain timeline point: dot, a small label ("Pickup · now, 11:04 PM") and a bold title.
/// The pickup on the itinerary; stops use [TourStopCard], the drop-off [TourDropoffCard].
class TourStopRow extends StatelessWidget {
  const TourStopRow({
    super.key,
    required this.marker,
    required this.title,
    this.label,
    this.markerColor = const Color(0xFF030744),
  });

  final String marker;
  final String title;
  final String? label;
  final Color markerColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TourMarker(text: marker, color: markerColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null) Text(label!, style: const TextStyle(color: Color(0xFF5A5F7D), fontSize: 12)),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF030744), fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The numbered dot on the timeline ("P", "1", "2", …).
class TourMarker extends StatelessWidget {
  const TourMarker({super.key, required this.text, this.color = const Color(0xFF007BFF)});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}
