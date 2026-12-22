import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pwa/models/tour_trip.model.dart';

/// Top of the tour during the trip: "TOUR · 5-HOUR PACKAGE", stops done, time left and a
/// bar of package time used. Ticks on its own timer, so only the header rebuilds.
class TourTripHeader extends StatefulWidget {
  const TourTripHeader({super.key, required this.trip, this.now});

  final TourTrip trip;

  /// For tests.
  final DateTime Function()? now;

  static const navy = Color(0xFF030744);
  static const green = Color(0xFF0B6B37);
  static const amber = Color(0xFFB26A00);
  static const red = Color(0xFFB3261E);

  @override
  State<TourTripHeader> createState() => _TourTripHeaderState();
}

class _TourTripHeaderState extends State<TourTripHeader> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && widget.trip.endsAt != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final packageMinutes = (trip.packageHours * 60).round();
    final endsAt = trip.endsAt;

    String clock;
    String caption;
    var color = TourTripHeader.green;
    var used = 0.0;
    if (endsAt == null) {
      clock = tourClock(packageMinutes);
      caption = 'starts at pickup';
    } else {
      final left = endsAt.difference((widget.now ?? DateTime.now)()).inMinutes;
      final ends = DateFormat.jm().format(endsAt);
      if (left >= 0) {
        clock = tourClock(left);
        caption = 'left · ends $ends';
        if (left <= 30) color = TourTripHeader.amber;
      } else {
        clock = '+${tourClock(-left)}';
        caption = 'over · ended $ends';
        color = TourTripHeader.red;
      }
      if (packageMinutes > 0) used = ((packageMinutes - left) / packageMinutes).clamp(0.0, 1.0);
    }

    final hours = trip.packageHours == trip.packageHours.roundToDouble()
        ? trip.packageHours.round().toString()
        : trip.packageHours.toString();
    final stops = trip.stops.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOUR · $hours-HOUR PACKAGE',
                    style: const TextStyle(
                      color: TourTripHeader.green,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$stops ${stops == 1 ? 'stop' : 'stops'} · ${trip.doneCount} done',
                    style: const TextStyle(color: TourTripHeader.navy, fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(clock, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(caption, style: const TextStyle(color: Color(0xFF5A5F7D), fontSize: 12)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: used,
            minHeight: 6,
            color: color,
            backgroundColor: const Color(0xFFE3F5EA),
          ),
        ),
      ],
    );
  }
}
