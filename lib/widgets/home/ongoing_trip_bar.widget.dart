import 'package:flutter/material.dart';
import 'package:pwa/widgets/button.widget.dart';

/// "Your trip" bar on the new home while a trip is in progress. Tap opens the trip.
class OngoingTripBar extends StatelessWidget {
  const OngoingTripBar({super.key, required this.status, required this.onTap});

  /// e.g. "Driver on the way".
  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WidgetButton(
      borderRadius: 14,
      mainColor: const Color(0xFF007BFF),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.electric_rickshaw_outlined, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Your trip', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(status, style: const TextStyle(color: Colors.white, fontSize: 13)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
