import 'package:flutter/material.dart';
import 'package:pwa/models/tour_route.model.dart';

/// Travel | For your stops | Package, side by side.
class TourTimeSummary extends StatelessWidget {
  const TourTimeSummary({
    super.key,
    required this.travelMinutes,
    required this.timeLeftMinutes,
    required this.packageMinutes,
  });

  final int travelMinutes;
  final int timeLeftMinutes;
  final int packageMinutes;

  static const _navy = Color(0xFF030744);
  static const _green = Color(0xFF0B6B37);
  static const _divider = Color(0xFFDCE2EE);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFFF2F5FB), borderRadius: BorderRadius.circular(14)),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _item('Travel', tourDuration(travelMinutes), _navy),
            const VerticalDivider(width: 1, thickness: 1, color: _divider),
            _item('For your stops', tourDuration(timeLeftMinutes), _green),
            const VerticalDivider(width: 1, thickness: 1, color: _divider),
            _item('Package', tourDuration(packageMinutes), _navy),
          ],
        ),
      ),
    );
  }

  Widget _item(String label, String value, Color color) => Expanded(
        child: Column(
          children: [
            Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF5A5F7D), fontSize: 12)),
          ],
        ),
      );
}
