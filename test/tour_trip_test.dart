import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/models/taxi_order.model.dart';
import 'package:pwa/models/tour_trip.model.dart';
import 'package:pwa/utils/map_types.dart' as gmaps;
import 'package:pwa/widgets/tour/tour_trip_header.widget.dart';
import 'package:pwa/widgets/tour/tour_trip_panel.widget.dart';

Map<String, dynamic> _tourJson({List<String> statuses = const ['pending', 'pending'], String? endsAt}) => {
      'id': 9,
      'included_hours': '5.0',
      'extended_hours': '0.0',
      'total': '1500.00',
      'started_at': endsAt == null ? null : '2026-12-21T01:00:00.000000Z',
      'ends_at': endsAt,
      'stops': [
        for (var i = statuses.length - 1; i >= 0; i--)
          {
            'id': 100 + i,
            'sequence': i + 1,
            'name': 'Stop ${i + 1}',
            'latitude': 9.7 + i,
            'longitude': '118.${i + 1}',
            'leg_km': '12.50',
            'leg_eta_minutes': 25,
            'status': statuses[i],
            'arrived_at': statuses[i] == 'pending' ? null : '2026-12-21T01:30:00.000000Z',
            'left_at': statuses[i] == 'done' ? '2026-12-21T02:10:00.000000Z' : null,
          },
      ],
    };

TourTrip _trip({List<String> statuses = const ['pending', 'pending'], String? endsAt}) =>
    TourTrip.fromJson(_tourJson(statuses: statuses, endsAt: endsAt))!;

Widget _panel(TourTrip trip, {bool started = true}) => MaterialApp(
      home: Scaffold(
        body: TourTripPanel(trip: trip, started: started, pickupAddress: 'San Manuel', dropoffAddress: 'San Manuel'),
      ),
    );

void main() {
  group('TourTrip', () {
    test('reads the tour and sorts stops by sequence', () {
      final trip = _trip(statuses: ['done', 'arrived'], endsAt: '2026-12-21T06:00:00.000000Z');
      expect(trip.packageHours, 5);
      expect(trip.stops.map((s) => s.name), ['Stop 1', 'Stop 2']);
      expect(trip.doneCount, 1);
      expect(trip.currentStop?.name, 'Stop 2');
      expect(trip.stops.first.leftAt, DateTime.utc(2026, 12, 21, 2, 10).toLocal());
    });

    test('status bar text follows the stops', () {
      expect(tourTripStatus(_trip()), 'Going to Stop 1');
      expect(tourTripStatus(_trip(statuses: ['arrived', 'pending'])), 'At Stop 1');
      expect(tourTripStatus(_trip(statuses: ['done', 'pending'])), 'Going to Stop 2');
      expect(tourTripStatus(_trip(statuses: ['done', 'done'])), 'Going to Drop-off');
    });

    test('directions go to the current stop, then the next one, then the drop-off', () {
      const dropoff = gmaps.LatLng(1, 2);
      double? lat(List<String> statuses) => _trip(statuses: statuses).headingTo(dropoff)?.lat;
      expect(lat(['pending', 'pending']), 9.7);
      expect(lat(['arrived', 'pending']), 9.7);
      expect(lat(['done', 'pending']), 10.7);
      expect(lat(['done', 'done']), 1);
      // Kept when the order is saved and read again; no position = no tour directions.
      expect(TourTrip.fromJson(_trip().toJson())?.headingTo(dropoff)?.lng, 118.1);
      expect(TourTrip(stops: [TourTripStop(id: 1, sequence: 1, name: 'A')]).headingTo(dropoff), isNull);
    });

    test('a taxi order without a tour is unchanged; with one it keeps it through toJson', () {
      final plain = TaxiOrder.fromJson({'id': 1, 'pickup_address': 'A'});
      expect(plain.tourOrder, isNull);
      expect(plain.toJson().containsKey('tour_order'), isFalse);

      final tour = TaxiOrder.fromJson({'id': 1, 'tour_order': _tourJson()});
      expect(TaxiOrder.fromJson(tour.toJson()).tourOrder?.stops.map((s) => s.id), [100, 101]);
    });

    test('clock text', () {
      expect(tourClock(192), '3:12');
      expect(tourClock(45), '0:45');
    });
  });

  group('TourTripHeader', () {
    Future<void> pump(WidgetTester tester, {String? endsAt}) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: TourTripHeader(
              trip: _trip(statuses: ['done', 'pending'], endsAt: endsAt),
              now: () => DateTime.utc(2026, 12, 21, 3).toLocal(),
            ),
          ),
        ));

    testWidgets('before pickup: the full package', (tester) async {
      await pump(tester);
      expect(find.text('TOUR · 5-HOUR PACKAGE'), findsOneWidget);
      expect(find.text('2 stops · 1 done'), findsOneWidget);
      expect(find.text('5:00'), findsOneWidget);
      expect(find.text('starts at pickup'), findsOneWidget);
    });

    testWidgets('time left and time over', (tester) async {
      await pump(tester, endsAt: '2026-12-21T06:12:00.000000Z');
      expect(find.text('3:12'), findsOneWidget);
      expect(find.textContaining('left · ends'), findsOneWidget);
      await pump(tester, endsAt: '2026-12-21T02:45:00.000000Z');
      expect(find.text('+0:15'), findsOneWidget);
    });
  });

  group('TourTripPanel', () {
    testWidgets('before pickup: every stop is still to come', (tester) async {
      await tester.pumpWidget(_panel(_trip(), started: false));
      expect(find.text('Pickup · San Manuel'), findsOneWidget);
      expect(find.textContaining('start when the driver picks you up'), findsOneWidget);
      expect(find.text('25 min · 12.5 km'), findsNWidgets(2));
      expect(find.text('Drop-off · San Manuel'), findsOneWidget);
    });

    testWidgets('on the way, then at a stop', (tester) async {
      await tester.pumpWidget(_panel(_trip()));
      await tester.pump();
      expect(find.textContaining('On the way · about 25 min'), findsOneWidget);

      await tester.pumpWidget(_panel(_trip(statuses: ['arrived', 'pending'])));
      await tester.pump();
      expect(find.textContaining("You're here since"), findsOneWidget);
    });

    testWidgets('many stops: drag up shows more, a fling down leaves the current stop, a tap opens all', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_panel(_trip(statuses: ['done', 'arrived', 'pending', 'pending', 'pending', 'pending', 'pending', 'pending'])));
      await tester.pump();
      double listHeight() => tester.getSize(find.byType(SingleChildScrollView)).height;
      final handle = find.text('TOUR · 5-HOUR PACKAGE');

      final start = listHeight();
      expect(start, closeTo(844 * 0.34, 1));

      await tester.drag(handle, const Offset(0, -150));
      await tester.pump();
      // The first few pixels are the touch slop before a drag starts.
      expect(listHeight(), greaterThan(start + 100));

      await tester.fling(handle, const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(listHeight(), closeTo(96, 1));
      expect(find.textContaining("You're here"), findsOneWidget);

      await tester.tap(handle);
      await tester.pumpAndSettle();
      expect(listHeight(), closeTo(844 * 0.62, 1));
    });

    testWidgets('done stops show their times; all done says drop-off is next', (tester) async {
      await tester.pumpWidget(_panel(_trip(statuses: ['done', 'pending'])));
      await tester.pump();
      expect(find.text('1 · Stop 1'), findsOneWidget);
      expect(find.textContaining('Done · '), findsOneWidget);

      await tester.pumpWidget(_panel(_trip(statuses: ['done', 'done'])));
      await tester.pump();
      expect(find.text('All stops done. On the way to drop-off.'), findsOneWidget);
      // With the ride to the drop-off (tours booked since drop-off was added).
      final json = _tourJson(statuses: ['done', 'done'])
        ..['dropoff_leg_km'] = '3.20'
        ..['dropoff_leg_minutes'] = 12;
      final trip = TourTrip.fromJson(json)!;
      expect(trip.dropoffLegMinutes, 12);
      expect(trip.dropoffLegKm, 3.2);
      await tester.pumpWidget(_panel(trip));
      await tester.pump();
      expect(find.text('All stops done. On the way · about 12 min'), findsOneWidget);
    });
  });
}
