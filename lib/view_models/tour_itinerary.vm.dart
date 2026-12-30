import 'dart:async';

import 'package:pwa/models/address.model.dart';
import 'package:pwa/models/coordinates.model.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/tour_route.model.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/requests/taxi.request.dart';
import 'package:pwa/requests/tour.request.dart';
import 'package:pwa/services/geocoder.service.dart';
import 'package:pwa/utils/data.dart';
import 'package:pwa/utils/functions.dart';
import 'package:stacked/stacked.dart';

/// Payment ids the app already uses for rides (Cash and TODA Load).
const tourCashPaymentId = 1;
const tourLoadPaymentId = 8;

/// After Book: looking for a driver, found one, or none was available.
enum TourBookingState { editing, searching, driverFound, noDriver }

/// Tour step 2: the picked spots in order, the legs and totals from the server,
/// Best order, payment and Book. After Book it stays here until a driver accepts
/// (or none is available, or the customer cancels).
class TourItineraryViewModel extends BaseViewModel {
  TourItineraryViewModel({
    required List<TourSpot> spots,
    TourRequest? request,
    Future<Address?> Function()? locatePickup,
    Future<Order?> Function()? currentBooking,
    Future<void> Function(int orderId)? cancelBooking,
    Stream<void> Function(String code)? bookingChanges,
    this.reorderDelay = const Duration(milliseconds: 600),
    this.checkEvery = const Duration(seconds: 5),
  })  : request = request ?? TourRequest(),
        _locatePickup = locatePickup ?? currentPickup,
        _currentBooking = currentBooking ?? TaxiRequest().ongoingOrderRequest,
        _cancelBooking = cancelBooking ?? _cancelOnServer,
        _bookingChanges = bookingChanges ?? _firestoreChanges,
        names = {for (final spot in spots) spot.id: spot.name},
        covers = {for (final spot in spots) spot.id: spot.cover},
        order = [for (final spot in spots) spot.id];

  final TourRequest request;
  final Future<Address?> Function() _locatePickup;
  final Future<Order?> Function() _currentBooking;
  final Future<void> Function(int orderId) _cancelBooking;
  final Stream<void> Function(String code) _bookingChanges;
  final Duration reorderDelay;

  /// How often the server is asked about the booking while searching.
  final Duration checkEvery;

  TourBookingState bookingState = TourBookingState.editing;
  int? bookedOrderId;
  DateTime? searchStartedAt;
  bool cancelling = false;

  /// Set by the view: opens the trip once a driver accepts.
  void Function()? onDriverFound;

  Timer? _checkTimer;
  StreamSubscription<void>? _changes;
  bool _checking = false;

  /// Spot names by id, so a reordered list shows right away (before the route reloads).
  final Map<int, String> names;

  /// Spot photos by id, for the timeline cards.
  final Map<int, String?> covers;
  List<int> order;
  Address? pickup;

  /// Where the tour ends; null = back at the pickup (the default).
  Address? dropoff;
  TourRoute? route;
  String? loadError;
  bool loadingRoute = false;

  /// Best order is being worked out (the Best order button shimmers).
  bool findingBestOrder = false;
  bool booking = false;
  int paymentId = tourCashPaymentId;
  Timer? _reorderTimer;
  int _routeRequest = 0;

  /// The route matches the order on screen (not stale after a reorder).
  bool get routeIsCurrent => route != null && _sameOrder(route!.spotIds, order);

  /// Booking needs a current route whose travel fits the package and whose drop-off is in
  /// the area (the server checks again).
  bool get canBook =>
      routeIsCurrent &&
      !route!.exceedsPackage &&
      route!.dropoffWarning == null &&
      !loadingRoute &&
      !booking &&
      !isWaitingForDriver;

  /// Booked and waiting (or a driver was just found): the itinerary can't change.
  bool get isWaitingForDriver =>
      bookingState == TourBookingState.searching || bookingState == TourBookingState.driverFound;

  Future<void> init() async {
    setBusy(true);
    loadError = null;
    pickup = await _locatePickup();
    if (pickup == null) {
      loadError = "We couldn't find your location. Turn on location and try again.";
      setBusy(false);
      return;
    }
    setBusy(false);
    await loadRoute();
  }

  Future<void> loadRoute() async {
    if (pickup == null) return init();
    final ticket = ++_routeRequest;
    loadingRoute = true;
    loadError = null;
    notifyListeners();
    try {
      final next = await request.route(pickup!, List.of(order), dropoff: dropoff);
      if (ticket != _routeRequest) return; // A newer order was asked for meanwhile.
      _setRoute(next);
    } catch (e) {
      if (ticket != _routeRequest) return;
      loadError = e.toString();
    }
    loadingRoute = false;
    notifyListeners();
  }

  /// Drag to reorder: the list moves now; the route reloads once the customer stops moving things.
  void reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;
    final next = List.of(order);
    next.insert(newIndex, next.removeAt(oldIndex));
    order = next;
    notifyListeners();
    _reorderTimer?.cancel();
    _reorderTimer = Timer(reorderDelay, loadRoute);
  }

  /// Puts the stops in the order with the least travel time. Returns minutes saved (null on error).
  Future<int?> useBestOrder() async {
    if (pickup == null) return null;
    _reorderTimer?.cancel();
    final ticket = ++_routeRequest;
    loadingRoute = true;
    findingBestOrder = true;
    loadError = null;
    notifyListeners();
    int? saved;
    try {
      final next = await request.bestOrder(pickup!, List.of(order), dropoff: dropoff);
      if (ticket != _routeRequest) return null;
      _setRoute(next);
      order = next.spotIds;
      saved = next.savedMinutes ?? 0;
    } catch (e) {
      if (ticket == _routeRequest) loadError = e.toString();
    }
    loadingRoute = false;
    findingBestOrder = false;
    notifyListeners();
    return saved;
  }

  /// A new drop-off (null: back at the pickup). The route reloads with the ride there.
  Future<void> setDropoff(Address? place) async {
    if (isWaitingForDriver) return;
    dropoff = place;
    notifyListeners();
    _reorderTimer?.cancel();
    await loadRoute();
  }

  /// A partner can only pay the way PPC TODA set for them.
  int? get partnerPaymentId => switch (route?.partnerPayment) {
        'cash' => tourCashPaymentId,
        'wallet' => tourLoadPaymentId,
        _ => null,
      };

  void _setRoute(TourRoute next) {
    route = next;
    paymentId = partnerPaymentId ?? paymentId;
  }

  void setPayment(int id) {
    if (paymentId == id || partnerPaymentId != null) return;
    paymentId = id;
    notifyListeners();
  }

  /// Books the tour (also "Try again"), then waits here for a driver.
  /// Returns the booking id; throws the server's message on failure.
  Future<int> book() async {
    if (!canBook) throw 'Please wait for the route to load.';
    booking = true;
    notifyListeners();
    try {
      final booked = await request.book(
        pickup: pickup!,
        spotIds: List.of(order),
        paymentMethodId: paymentId,
        dropoff: dropoff,
      );
      bookedOrderId = booked.id;
      bookingState = TourBookingState.searching;
      searchStartedAt = DateTime.now();
      _watch(booked.code);
      return booked.id;
    } finally {
      booking = false;
      notifyListeners();
    }
  }

  /// Cancel while looking for a driver: back to the itinerary to change it or book again.
  Future<void> cancelSearch() async {
    final id = bookedOrderId;
    if (id == null || bookingState != TourBookingState.searching || cancelling) return;
    cancelling = true;
    notifyListeners();
    try {
      await _cancelBooking(id);
      _stopWatching();
      bookingState = TourBookingState.editing;
      bookedOrderId = null;
    } finally {
      cancelling = false;
      notifyListeners();
    }
    // A driver may have accepted just before the cancel: the server answer decides.
  }

  /// "Change spots" after no driver was found: the itinerary is editable again.
  void backToEditing() {
    _stopWatching();
    bookingState = TourBookingState.editing;
    bookedOrderId = null;
    notifyListeners();
  }

  void _watch(String? code) {
    _stopWatching();
    _checkTimer = Timer.periodic(checkEvery, (_) => checkBooking());
    // Firestore only tells us something changed; the server says what.
    if (code != null && code.isNotEmpty) {
      _changes = _bookingChanges(code).listen((_) => checkBooking(), onError: (_) {});
    }
  }

  void _stopWatching() {
    _checkTimer?.cancel();
    _checkTimer = null;
    _changes?.cancel();
    _changes = null;
  }

  /// Asks the server about the booking. A driver → trip; no booking any more → no driver.
  /// Connection errors keep searching.
  Future<void> checkBooking() async {
    if (bookingState != TourBookingState.searching || _checking) return;
    _checking = true;
    try {
      final current = await _currentBooking();
      if (bookingState != TourBookingState.searching) return;
      final status = (current?.status ?? '').trim().toLowerCase();
      if (current == null || current.id != bookedOrderId || status == 'cancelled' || status == 'failed') {
        // Dispatch found no tour driver and cancelled it (or it ended some other way).
        _stopWatching();
        bookingState = TourBookingState.noDriver;
        notifyListeners();
      } else if (status != 'pending' || current.driverId != null || current.driver != null) {
        _stopWatching();
        bookingState = TourBookingState.driverFound;
        notifyListeners();
        onDriverFound?.call();
      }
    } catch (_) {
      // Offline for a moment: keep searching.
    } finally {
      _checking = false;
    }
  }

  @override
  void dispose() {
    _reorderTimer?.cancel();
    _stopWatching();
    super.dispose();
  }

  static Future<void> _cancelOnServer(int orderId) async {
    final response = await TaxiRequest().cancelOrderRequest(
      id: orderId,
      rebook: false,
      reason: 'Cancelled while finding a tour driver',
    );
    if (!response.allGood) throw response.message;
  }

  static Stream<void> _firestoreChanges(String code) =>
      fbStore.collection('orders').doc(code).snapshots().map((_) {});

  static bool _sameOrder(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// The pickup the Tricycle screen already has, else the phone's location (named by the geocoder).
  static Future<Address?> currentPickup() async {
    if (pickupAddress != null) return pickupAddress;
    final latLng = await getMyLatLng();
    if (latLng == null || !hasRealLocationFix) return null;
    final coordinates = Coordinates(latLng.lat, latLng.lng);
    try {
      final found = await GeocoderService().findAddressesFromCoordinates(coordinates);
      if (found.isNotEmpty && (found.first.addressLine ?? '').isNotEmpty) return found.first;
    } catch (_) {}
    return Address(coordinates: coordinates, addressLine: 'Your location');
  }
}
