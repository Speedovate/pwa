import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' show GetMaterialApp;
import 'package:pwa/models/address.model.dart';
import 'package:pwa/models/coordinates.model.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/tour_route.model.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/requests/tour.request.dart';
import 'package:pwa/view_models/tour_itinerary.vm.dart';
import 'package:pwa/views/tour/tour_itinerary.view.dart';
import 'package:pwa/widgets/shimmer.widget.dart';
import 'package:pwa/widgets/tour/tour_searching_bar.widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds routes from memory: tests never call the server.
class _FakeTourRequest extends TourRequest {
  _FakeTourRequest({this.legMinutes = 20, this.bestOrderIds});

  /// Minutes for every leg (5 hr package = 300 min).
  int legMinutes;
  final List<int>? bestOrderIds;
  final routeCalls = <List<int>>[];
  final routeDropoffs = <Address?>[];
  ({List<int> spotIds, int paymentMethodId, Address? dropoff})? booked;

  /// When set, routes warn that the drop-off is outside the area.
  bool dropoffOutside = false;
  String? failBookWith;

  /// Partner accounts: the server's `partner_payment`.
  String? partnerPayment;

  /// When set, best order waits for it (to see the loading state).
  Completer<void>? holdBestOrder;

  @override
  Future<TourRoute> route(Address pickup, List<int> spotIds, {Address? dropoff}) async {
    routeCalls.add(spotIds);
    routeDropoffs.add(dropoff);
    return TourRoute.fromJson(_routeJson(spotIds, legMinutes, dropoff: dropoff, outside: dropoffOutside)
      ..['partner_payment'] = partnerPayment);
  }

  @override
  Future<TourRoute> bestOrder(Address pickup, List<int> spotIds, {Address? dropoff}) async {
    await holdBestOrder?.future;
    final json = _routeJson(bestOrderIds ?? spotIds, legMinutes, dropoff: dropoff);
    json['best_order'] = {'method': 'exact', 'original_travel_minutes': 90, 'saved_minutes': 15};
    return TourRoute.fromJson(json);
  }

  @override
  Future<({int id, String? code})> book(
      {required Address pickup, required List<int> spotIds, required int paymentMethodId, Address? dropoff}) async {
    if (failBookWith != null) throw failBookWith!;
    booked = (spotIds: spotIds, paymentMethodId: paymentMethodId, dropoff: dropoff);
    return (id: 501, code: 'ABC');
  }
}

Map<String, dynamic> _routeJson(List<int> ids, int legMinutes, {Address? dropoff, bool outside = false}) {
  final travel = legMinutes * ids.length;
  return {
    'dropoff': {
      'same_as_pickup': dropoff == null,
      'leg': {'km': 3.0, 'minutes': 12},
      'earliest_arrival': '2026-12-21T11:30:00+08:00',
    },
    'stops': [
      for (var i = 0; i < ids.length; i++)
        {
          'sequence': i + 1,
          'spot': {'id': ids[i], 'name': 'Spot ${ids[i]}'},
          'leg': {'km': 4.5, 'minutes': legMinutes},
          'earliest_arrival': '2026-12-21T09:${(10 + i).toString().padLeft(2, '0')}:00+08:00',
          'hours': {'closed': false, 'all_day': true, 'label': 'Open 24 hours'},
          'open_on_arrival': true,
        },
    ],
    'total_km': 4.5 * ids.length,
    'total_travel_minutes': travel,
    'package_minutes': 300,
    'time_left_minutes': travel > 300 ? 0 : 300 - travel,
    'price': {'package_hours': 5, 'package_price': 2500, 'markup': 300, 'total': 2800},
    'warnings': [
      if (outside)
        {'type': 'dropoff_outside_area', 'spot_id': null, 'message': 'The drop-off is outside your area.'},
      if (travel > 300)
        {'type': 'travel_exceeds_package', 'spot_id': null, 'message': 'Travel alone takes too long. Remove a spot.'},
    ],
  };
}

TourSpot _spot(int id) => TourSpot.fromJson({'id': id, 'name': 'Spot $id'});

final _pickup = Address(coordinates: Coordinates(9.73, 118.74), addressLine: 'Rizal Ave');

/// The booking as the server sees it, and the cancels sent: tests never call the server.
class _FakeBooking {
  Order? current;
  Object? checkError;
  String? failCancelWith;
  final cancelled = <int>[];
  final changes = StreamController<void>.broadcast();

  Future<Order?> get() async {
    if (checkError != null) throw checkError!;
    return current;
  }

  Future<void> cancel(int id) async {
    if (failCancelWith != null) throw failCancelWith!;
    cancelled.add(id);
  }
}

Order _order(String status, {int? driverId}) => Order(id: 501, status: status, driverId: driverId);

TourItineraryViewModel _vm(_FakeTourRequest request, {List<int> ids = const [1, 2], _FakeBooking? booking}) {
  final fake = booking ?? _FakeBooking();
  return TourItineraryViewModel(
    spots: [for (final id in ids) _spot(id)],
    request: request,
    locatePickup: () async => _pickup,
    currentBooking: fake.get,
    cancelBooking: fake.cancel,
    bookingChanges: (_) => fake.changes.stream,
    reorderDelay: Duration.zero,
    checkEvery: const Duration(hours: 1), // tests nudge through [_FakeBooking.changes]
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('TourRoute.fromJson', () {
    test('reads stops, totals, price and warnings', () {
      final route = TourRoute.fromJson(_routeJson([3, 1], 200));
      expect(route.spotIds, [3, 1]);
      expect(route.stops.first.legMinutes, 200);
      expect(route.stops.first.legKm, 4.5);
      expect(route.totalTravelMinutes, 400);
      expect(route.price, 2800);
      expect(route.packageHours, 5);
      expect(route.exceedsPackage, isTrue);
      expect(route.savedMinutes, isNull);
    });

    test('reads a closed-on-arrival warning for its spot', () {
      final json = _routeJson([1], 20);
      json['warnings'] = [
        {'type': 'closed_on_arrival', 'spot_id': 1, 'message': 'Spot 1 closes before you arrive.'},
      ];
      final route = TourRoute.fromJson(json);
      expect(route.exceedsPackage, isFalse);
      expect(route.warningFor(1)?.message, 'Spot 1 closes before you arrive.');
      expect(route.warningFor(2), isNull);
    });

    test('tourDuration reads like the server', () {
      expect(tourDuration(45), '45 min');
      expect(tourDuration(60), '1 hr');
      expect(tourDuration(80), '1 hr 20 min');
    });
  });

  group('TourItineraryViewModel', () {
    test('loads the route for the picked order and can book it', () async {
      final request = _FakeTourRequest();
      final vm = _vm(request);
      await vm.init();
      expect(request.routeCalls, [
        [1, 2],
      ]);
      expect(vm.canBook, isTrue);

      vm.setPayment(tourLoadPaymentId);
      expect(await vm.book(), 501);
      expect(request.booked?.spotIds, [1, 2]);
      expect(request.booked?.paymentMethodId, tourLoadPaymentId);
      expect(vm.bookingState, TourBookingState.searching);
      expect(vm.canBook, isFalse);
      vm.dispose();
    });

    test('a partner pays only the way set for them', () async {
      for (final (mode, id, other) in [
        ('wallet', tourLoadPaymentId, tourCashPaymentId),
        ('cash', tourCashPaymentId, tourLoadPaymentId),
      ]) {
        final request = _FakeTourRequest()..partnerPayment = mode;
        final vm = _vm(request);
        await vm.init();
        expect(vm.paymentId, id);
        vm.setPayment(other);
        await vm.book();
        expect(request.booked?.paymentMethodId, id);
        vm.dispose();
      }
    });

    test('drop-off: back at the pickup by default; another place reloads the route and is booked', () async {
      final request = _FakeTourRequest();
      final vm = _vm(request);
      await vm.init();
      expect(request.routeDropoffs.single, isNull);
      expect(vm.route?.dropoff?.sameAsPickup, isTrue);

      final hotel = Address(coordinates: Coordinates(9.742, 118.748), addressLine: 'Hotel Centro');
      await vm.setDropoff(hotel);
      expect(request.routeDropoffs.last?.addressLine, 'Hotel Centro');
      expect(vm.route?.dropoff?.sameAsPickup, isFalse);

      await vm.book();
      expect(request.booked?.dropoff?.addressLine, 'Hotel Centro');
      vm.dispose();
    });

    test('a drop-off outside the area blocks Book', () async {
      final request = _FakeTourRequest()..dropoffOutside = true;
      final vm = _vm(request);
      await vm.init();
      expect(vm.route?.dropoffWarning, isNotNull);
      expect(vm.canBook, isFalse);
      vm.dispose();
    });

    test('stays searching while pending, then a driver opens the trip once', () async {
      final booking = _FakeBooking()..current = _order('pending');
      final vm = _vm(_FakeTourRequest(), booking: booking);
      var opened = 0;
      vm.onDriverFound = () => opened++;
      await vm.init();
      await vm.book();

      await vm.checkBooking();
      expect(vm.bookingState, TourBookingState.searching);

      booking.checkError = 'offline';
      await vm.checkBooking();
      expect(vm.bookingState, TourBookingState.searching);

      booking
        ..checkError = null
        ..current = _order('preparing', driverId: 7);
      booking.changes.add(null); // Firestore says the order changed
      await pumpEventQueue();
      expect(vm.bookingState, TourBookingState.driverFound);
      await vm.checkBooking();
      expect(opened, 1);
      vm.dispose();
    });

    test('no booking any more means no tour driver; Try again books again', () async {
      final request = _FakeTourRequest();
      final booking = _FakeBooking()..current = _order('pending');
      final vm = _vm(request, booking: booking);
      await vm.init();
      await vm.book();

      booking.current = null; // dispatch cancelled it
      await vm.checkBooking();
      expect(vm.bookingState, TourBookingState.noDriver);

      booking.current = _order('pending');
      request.booked = null;
      await vm.book();
      expect(request.booked, isNotNull);
      expect(vm.bookingState, TourBookingState.searching);

      booking.current = _order('cancelled');
      await vm.checkBooking();
      expect(vm.bookingState, TourBookingState.noDriver);
      vm.backToEditing();
      expect(vm.bookingState, TourBookingState.editing);
      expect(vm.canBook, isTrue);
      vm.dispose();
    });

    test('cancel while searching goes back to editing; a failed cancel keeps searching', () async {
      final booking = _FakeBooking()..current = _order('pending');
      final vm = _vm(_FakeTourRequest(), booking: booking);
      await vm.init();
      await vm.book();

      booking.failCancelWith = 'Booking already accepted.';
      await expectLater(vm.cancelSearch(), throwsA('Booking already accepted.'));
      expect(vm.bookingState, TourBookingState.searching);

      booking.failCancelWith = null;
      await vm.cancelSearch();
      expect(booking.cancelled, [501]);
      expect(vm.bookingState, TourBookingState.editing);
      expect(vm.bookedOrderId, isNull);
      vm.dispose();
    });

    test('a reorder hides the old route until the new one loads', () async {
      final request = _FakeTourRequest();
      final vm = TourItineraryViewModel(
        spots: [_spot(1), _spot(2), _spot(3)],
        request: request,
        locatePickup: () async => _pickup,
        reorderDelay: const Duration(milliseconds: 20),
      );
      await vm.init();
      vm.reorder(0, 3); // Spot 1 to the end.
      expect(vm.order, [2, 3, 1]);
      expect(vm.routeIsCurrent, isFalse);
      expect(vm.canBook, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(request.routeCalls.last, [2, 3, 1]);
      expect(vm.canBook, isTrue);
    });

    test('best order takes the order from the server', () async {
      final request = _FakeTourRequest(bestOrderIds: [2, 1]);
      final vm = _vm(request);
      await vm.init();
      expect(await vm.useBestOrder(), 15);
      expect(vm.order, [2, 1]);
      expect(vm.routeIsCurrent, isTrue);
    });

    test('travel longer than the package blocks Book', () async {
      final vm = _vm(_FakeTourRequest(legMinutes: 200));
      await vm.init();
      expect(vm.route!.exceedsPackage, isTrue);
      expect(vm.canBook, isFalse);
    });

    test('no location: shows how to fix it', () async {
      final vm = TourItineraryViewModel(
        spots: [_spot(1)],
        request: _FakeTourRequest(),
        locatePickup: () async => null,
      );
      await vm.init();
      expect(vm.route, isNull);
      expect(vm.loadError, contains('Turn on location'));
    });
  });

  group('TourItineraryView', () {
    // A passed-in view model isn't disposed by the screen: tests that book stop it with [stop].
    late TourItineraryViewModel lastVm;
    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox()); // also stops the elapsed-time ticker
      lastVm.dispose();
    }

    Future<_FakeTourRequest> pump(WidgetTester tester,
        {int legMinutes = 20, _FakeBooking? booking, VoidCallback? onBooked}) async {
      // A phone-sized screen, so the whole itinerary (to Best order) is built.
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final request = _FakeTourRequest(legMinutes: legMinutes);
      final vm = _vm(request, booking: booking);
      lastVm = vm;
      await tester.pumpWidget(GetMaterialApp(
        home: TourItineraryView(spots: [_spot(1), _spot(2)], onBooked: onBooked, viewModel: vm),
      ));
      await tester.pumpAndSettle();
      return request;
    }

    testWidgets('shows pickup, stops, legs, times and the price', (tester) async {
      await pump(tester);
      expect(find.text('Rizal Ave'), findsOneWidget);
      expect(find.text('Spot 1'), findsOneWidget);
      expect(find.text('Spot 2'), findsOneWidget);
      expect(find.text('20 min · 4.5 km'), findsNWidgets(2));
      expect(find.text('40 min'), findsOneWidget); // Travel
      expect(find.text('4 hr 20 min'), findsOneWidget); // Time for your stops
      expect(find.text('₱2,800'), findsOneWidget);
      expect(find.text('Book tour'), findsOneWidget);
      expect(find.text('Best order'), findsOneWidget);
      // The tour ends back at the pickup unless changed; the ride there shows too.
      expect(find.text('DROP-OFF'), findsOneWidget);
      expect(find.text('Same as your pickup'), findsOneWidget);
      expect(find.text('Arrive ~11:30 AM · 12 min from the last spot'), findsOneWidget);
      expect(find.text('Change drop-off'), findsOneWidget);
      expect(find.text('Use pickup'), findsNothing); // already the pickup
      expect(find.text('12 min · 3.0 km'), findsOneWidget);
    });

    testWidgets('travel longer than the package shows why and blocks Book', (tester) async {
      final request = await pump(tester, legMinutes: 200);
      expect(find.text('Travel alone takes too long. Remove a spot.'), findsOneWidget);
      await tester.tap(find.text('Book tour'), warnIfMissed: false);
      await tester.pump();
      expect(request.booked, isNull);
    });

    testWidgets('Best order shimmers while it works, then shows the result', (tester) async {
      final request = await pump(tester);
      request.holdBestOrder = Completer<void>();
      expect(tester.widget<Shimmer>(find.byType(Shimmer)).active, isFalse);

      await tester.tap(find.text('Best order'));
      await tester.pump();
      expect(tester.widget<Shimmer>(find.byType(Shimmer)).active, isTrue);
      expect(find.text('Finding the best order…'), findsOneWidget);

      request.holdBestOrder!.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<Shimmer>(find.byType(Shimmer)).active, isFalse);
      expect(find.text('Best order'), findsOneWidget);
      expect(find.text('Saved 15 min of travel.'), findsOneWidget);
    });

    Future<void> tapBook(WidgetTester tester) async {
      await tester.tap(find.text('Book tour'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    /// Book with the drop-off at the pickup, and say yes to the question.
    Future<void> bookAtPickup(WidgetTester tester) async {
      await tapBook(tester);
      await tester.tap(find.text('Yes, book'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('Book asks before ending the tour at the pickup; closing it books nothing', (tester) async {
      final request = await pump(tester);
      await tapBook(tester);
      expect(find.text('Same as your pickup?'), findsOneWidget);
      expect(find.textContaining('will end where it starts: Rizal Ave.'), findsOneWidget);
      expect(find.text('Change'), findsOneWidget);
      expect(request.booked, isNull);

      await tester.tapAt(const Offset(10, 10)); // outside the dialog
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Same as your pickup?'), findsNothing);
      expect(request.booked, isNull);
      expect(tester.takeException(), isNull);

      await bookAtPickup(tester);
      expect(request.booked, isNotNull);
      expect(request.booked!.dropoff, isNull);
      await stop(tester);
    });

    testWidgets('Book with another drop-off does not ask', (tester) async {
      final request = await pump(tester);
      await lastVm.setDropoff(Address(coordinates: Coordinates(9.74, 118.75), addressLine: 'Hotel Centro'));
      await tester.pump();
      await tapBook(tester);
      expect(find.text('Same as your pickup?'), findsNothing);
      expect(request.booked?.dropoff?.addressLine, 'Hotel Centro');
      await stop(tester);
    });

    testWidgets('a failed booking shows the server message', (tester) async {
      final request = await pump(tester)
        ..failBookWith = 'You already have an ongoing booking.';
      await bookAtPickup(tester);
      expect(find.text('You already have an ongoing booking.'), findsOneWidget);
      expect(request.booked, isNull);
    });

    testWidgets('after Book it stays here finding a driver, then opens the trip', (tester) async {
      final booking = _FakeBooking()..current = _order('pending');
      var opened = 0;
      await pump(tester, booking: booking, onBooked: () => opened++);

      await bookAtPickup(tester);
      expect(find.byType(TourSearchingBar), findsOneWidget);
      expect(find.text('Finding a tour driver…'), findsOneWidget);
      expect(find.text('Book tour'), findsNothing);
      expect(find.text('Best order'), findsNothing); // locked while waiting
      expect(opened, 0);

      booking.current = _order('preparing', driverId: 7);
      booking.changes.add(null);
      await tester.pump();
      await tester.pump();
      expect(find.text('Driver found!'), findsOneWidget);
      expect(find.text('Cancel booking'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(opened, 1);
      await stop(tester);
    });

    testWidgets('no driver shows Try again and Change spots; Cancel goes back to Book', (tester) async {
      final booking = _FakeBooking()..current = _order('pending');
      final request = await pump(tester, booking: booking);
      await bookAtPickup(tester);

      await tester.tap(find.text('Cancel booking'));
      await tester.pump();
      await tester.pump();
      expect(booking.cancelled, [501]);
      expect(find.text('Book tour'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4)); // let the snackbar go

      await bookAtPickup(tester);
      booking.current = null;
      booking.changes.add(null);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('No tour driver is available right now.'), findsOneWidget);
      expect(find.text('Change spots'), findsOneWidget);

      request.booked = null;
      booking.current = _order('pending');
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(request.booked, isNotNull);
      expect(find.text('Finding a tour driver…'), findsOneWidget);
      await stop(tester);
    });
  });
}
