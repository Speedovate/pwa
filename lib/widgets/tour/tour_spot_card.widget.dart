import 'package:flutter/material.dart';
import 'package:pwa/constants/colors.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/widgets/button.widget.dart';
import 'package:pwa/widgets/tour/opening_hours_badge.widget.dart';
import 'package:pwa/widgets/tour/tour_spot_photo.widget.dart';

/// One spot in the Tour list: cover, name, short description, today's hours and a
/// select button. Closed today: greyed out and the select button is off.
class TourSpotCard extends StatelessWidget {
  const TourSpotCard({
    super.key,
    required this.spot,
    required this.selected,
    required this.onTap,
    required this.onToggle,
  });

  final TourSpot spot;
  final bool selected;

  /// Opens the details.
  final VoidCallback onTap;

  /// Adds or removes the spot. Null hides the button (closed today).
  final VoidCallback? onToggle;

  static const _navy = Color(0xFF030744);
  static const _blue = Color(0xFF007BFF);

  @override
  Widget build(BuildContext context) {
    final onToggle = this.onToggle;
    final card = Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? _blue : _navy.withValues(alpha: 0.15),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          TourSpotPhoto(url: spot.cover),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spot.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (spot.shortDescription.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    spot.shortDescription,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _navy.withValues(alpha: 0.7), fontSize: 12, height: 1.3),
                  ),
                ],
                const SizedBox(height: 6),
                OpeningHoursBadge(hours: spot.today, openNow: spot.openNow),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (onToggle != null)
            Semantics(
              button: true,
              selected: selected,
              label: selected ? 'Remove ${spot.name}' : 'Add ${spot.name}',
              child: WidgetButton(
                borderRadius: 1000,
                mainColor: selected ? _blue : Colors.white,
                useDefaultHoverColor: false,
                onTap: onToggle,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _blue, width: 1.5),
                  ),
                  child: Icon(
                    selected ? Icons.check_rounded : Icons.add_rounded,
                    color: selected ? Colors.white : _blue,
                    size: 20,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Opacity(
      opacity: spot.closedToday ? 0.5 : 1,
      child: WidgetButton(
        borderRadius: 12,
        mainColor: selected ? destinationIdleColor : Colors.white,
        useDefaultHoverColor: false,
        onTap: onTap,
        child: card,
      ),
    );
  }
}
