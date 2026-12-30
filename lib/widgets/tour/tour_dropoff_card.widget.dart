import 'package:flutter/material.dart';
import 'package:pwa/widgets/tour/tour_stop_row.widget.dart';

/// The end of the tour on the itinerary: a red "D" dot, then a card like a stop's with a
/// pin, the place ("Same as your pickup" by default), when they get there, and Change.
class TourDropoffCard extends StatelessWidget {
  const TourDropoffCard({
    super.key,
    required this.place,
    this.detail,
    this.onChange,
    this.onUsePickup,
    this.footer,
  });

  final String place;

  /// "Arrive ~5:40 PM · 12 min from the last spot"; null while the route loads.
  final String? detail;

  /// Null hides the buttons (while waiting for a driver).
  final VoidCallback? onChange;

  /// Shown only when another place than the pickup is chosen.
  final VoidCallback? onUsePickup;
  final Widget? footer;

  static const _navy = Color(0xFF030744);
  static const _red = Colors.red;
  static const _blue = Color(0xFF007BFF);
  static const _blueText = Color(0xFF0062CC);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(padding: EdgeInsets.only(top: 20), child: TourMarker(text: 'D', color: _red)),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _red.shade100, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(color: _red.shade50, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.location_on_rounded, color: _red, size: 28),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DROP-OFF',
                            style: TextStyle(color: _red, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            place,
                            maxLines: 2,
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
                  ],
                ),
                if (onChange != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onChange,
                          icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                          label: const Text('Change drop-off'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _blueText,
                            minimumSize: const Size.fromHeight(44),
                            side: const BorderSide(color: _blue, width: 1.5),
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      if (onUsePickup != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: onUsePickup,
                          style: TextButton.styleFrom(
                            foregroundColor: _blueText,
                            minimumSize: const Size(44, 44),
                            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                          child: const Text('Use pickup'),
                        ),
                      ],
                    ],
                  ),
                ],
                if (footer != null) ...[const SizedBox(height: 8), footer!],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
