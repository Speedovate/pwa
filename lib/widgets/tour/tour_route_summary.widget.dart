import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pwa/models/tour_route.model.dart' show tourDuration;
import 'package:pwa/models/tour_trip.model.dart';
import 'package:pwa/widgets/tour/tour_trip_row.widget.dart';

/// Where a booked tour went, for the booking details and receipt: pickup, every spot in
/// order with the times the driver marked, then the drop-off. [ended] is true once the
/// booking is completed or cancelled: a spot that wasn't reached then says "Not visited".
class TourRouteSummary extends StatelessWidget {
  const TourRouteSummary({
    super.key,
    required this.tour,
    required this.ended,
    this.pickupAddress,
    this.dropoffAddress,
  });

  final TourTrip tour;
  final bool ended;
  final String? pickupAddress;
  final String? dropoffAddress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TourTripRow(
          marker: TourTripMarker.pickupDone,
          line: TourTripLine.solid,
          child: TourTripText(
            title: _place('Pickup', pickupAddress),
            subtitle: tour.startedAt == null ? null : _time(tour.startedAt!),
          ),
        ),
        for (final stop in tour.stops)
          TourTripRow(
            marker: stop.isDone ? TourTripMarker.done : TourTripMarker.upcoming,
            number: stop.sequence,
            line: stop.isDone ? TourTripLine.solid : TourTripLine.dashed,
            child: TourTripText(
              title: '${stop.sequence} · ${stop.name}',
              subtitle: _stopText(stop),
              muted: ended && !stop.isDone && !stop.isArrived,
            ),
          ),
        TourTripRow(
          marker: TourTripMarker.dropoff,
          line: TourTripLine.none,
          child: TourTripText(
            title: _place('Drop-off', dropoffAddress),
          ),
        ),
      ],
    );
  }

  /// "9:24 AM – 10:20 AM", "Arrived 9:24 AM", "Not visited", or the ride there while the tour is on.
  String _stopText(TourTripStop stop) {
    final arrived = stop.arrivedAt, left = stop.leftAt;
    if (stop.isDone) return arrived == null || left == null ? 'Done' : '${_time(arrived)} – ${_time(left)}';
    if (stop.isArrived) return arrived == null ? 'Arrived' : 'Arrived ${_time(arrived)}';
    if (ended) return 'Not visited';
    return '${tourDuration(stop.legMinutes)} · ${stop.legKm.toStringAsFixed(1)} km';
  }

  String _place(String label, String? address) =>
      address == null || address.trim().isEmpty ? label : '$label · ${address.trim()}';

  static String _time(DateTime value) => DateFormat.jm().format(value);
}
