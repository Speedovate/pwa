import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/taxi_order.model.dart';
import 'package:pwa/models/tour_trip.model.dart';
import 'package:pwa/widgets/booking_summary_card.dart';
import 'package:pwa/widgets/tour/tour_route_summary.widget.dart';

Widget _summary({required bool ended}) => MaterialApp(
      home: Scaffold(
        body: TourRouteSummary(
          tour: TourTrip.fromJson(_tour())!,
          ended: ended,
          pickupAddress: 'Rizal Ave',
          dropoffAddress: 'Airport',
        ),
      ),
    );

Map<String, dynamic> _tour() => {
      'started_at': '2026-12-30T01:00:00.000000Z',
      'stops': [
        {'id': 1, 'sequence': 1, 'name': 'Baywalk', 'latitude': 9.74, 'longitude': 118.73, 'status': 'done',
          'arrived_at': '2026-12-30T01:24:00.000000Z', 'left_at': '2026-12-30T02:20:00.000000Z'},
        {'id': 2, 'sequence': 2, 'name': 'Baker Hill', 'latitude': 9.77, 'longitude': 118.75, 'status': 'arrived',
          'arrived_at': '2026-12-30T02:40:00.000000Z'},
        {'id': 3, 'sequence': 3, 'name': 'Mitra Ranch', 'latitude': 9.78, 'longitude': 118.76, 'status': 'pending',
          'leg_km': '2.50', 'leg_eta_minutes': 5},
      ],
    };

String _time(String utc) => DateFormat.jm().format(DateTime.parse(utc).toLocal());

void main() {
  testWidgets('a finished tour lists every spot with its times, and what was not visited', (tester) async {
    await tester.pumpWidget(_summary(ended: true));
    expect(find.text('Pickup · Rizal Ave'), findsOneWidget);
    expect(find.text('1 · Baywalk'), findsOneWidget);
    expect(find.text('${_time('2026-12-30T01:24:00Z')} – ${_time('2026-12-30T02:20:00Z')}'), findsOneWidget);
    expect(find.text('Arrived ${_time('2026-12-30T02:40:00Z')}'), findsOneWidget);
    expect(find.text('3 · Mitra Ranch'), findsOneWidget);
    expect(find.text('Not visited'), findsOneWidget);
    expect(find.text('Drop-off · Airport'), findsOneWidget);
  });

  testWidgets('while the tour is on, a spot ahead shows the ride there', (tester) async {
    await tester.pumpWidget(_summary(ended: false));
    expect(find.text('Not visited'), findsNothing);
    expect(find.text('5 min · 2.5 km'), findsOneWidget);
  });

  testWidgets('the booking card shows the stops for a tour, and pickup and drop-off for a ride', (tester) async {
    Widget card(TourTrip? tour) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BookingSummaryCard(
                fareText: '1700',
                order: Order(
                  id: 1,
                  status: 'delivered',
                  paymentMethodId: 1,
                  taxiOrder: TaxiOrder(pickupAddress: 'Rizal Ave', dropoffAddress: 'Airport', tourOrder: tour),
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(card(TourTrip.fromJson(_tour())));
    expect(find.text('Tour Booking'), findsOneWidget);
    expect(find.text('1 · Baywalk'), findsOneWidget);
    expect(find.text('Not visited'), findsOneWidget);
    await tester.pumpWidget(card(null));
    expect(find.byType(TourRouteSummary), findsNothing);
    expect(find.text('Rizal Ave'), findsOneWidget);
    expect(find.text('Airport'), findsOneWidget);
  });
}
