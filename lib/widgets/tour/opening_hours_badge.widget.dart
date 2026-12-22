import 'package:flutter/material.dart';
import 'package:pwa/models/tour_spot.model.dart';

/// "Open · 8:00 AM – 5:00 PM", "Closed now · …", "Open 24 hours" or "Closed today".
/// Used on the spot card and the spot details.
class OpeningHoursBadge extends StatelessWidget {
  const OpeningHoursBadge({
    super.key,
    required this.hours,
    this.openNow = true,
  });

  final TourHours hours;

  /// From the server; false outside today's hours.
  final bool openNow;

  static const _green = Color(0xFF1B8A3A);
  static const _amber = Color(0xFFB26A00);

  @override
  Widget build(BuildContext context) {
    final String text;
    final Color color;
    if (hours.closed) {
      text = 'Closed today';
      color = Colors.grey.shade600;
    } else if (hours.allDay) {
      text = 'Open 24 hours';
      color = _green;
    } else {
      text = '${openNow ? 'Open' : 'Closed now'} · ${hours.label}';
      color = openNow ? _green : _amber;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule_rounded, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
