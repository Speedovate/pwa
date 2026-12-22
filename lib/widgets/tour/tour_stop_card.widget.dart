import 'package:flutter/material.dart';
import 'package:pwa/widgets/tour/tour_spot_photo.widget.dart';
import 'package:pwa/widgets/tour/tour_stop_row.widget.dart';

/// One stop on the itinerary timeline: numbered dot, then a card with the spot photo,
/// name, arrival and hours, an optional trailing widget (drag handle) and an optional
/// [footer] (a warning).
class TourStopCard extends StatelessWidget {
  const TourStopCard({
    super.key,
    required this.number,
    required this.name,
    this.photoUrl,
    this.detail,
    this.trailing,
    this.footer,
  });

  final int number;
  final String name;
  final String? photoUrl;

  /// "Arrive ~12:02 AM · Open 8:27 AM – 11:59 PM"; null while the route loads.
  final String? detail;
  final Widget? trailing;
  final Widget? footer;

  static const _navy = Color(0xFF030744);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 20), child: TourMarker(text: '$number')),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE3E7F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TourSpotPhoto(url: photoUrl, size: 52, radius: 10),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          if (detail != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              detail!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF5A5F7D), fontSize: 12, height: 1.3),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
                if (footer != null) ...[const SizedBox(height: 8), footer!],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
