import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/constants/api.dart';
import 'package:pwa/models/api_response.model.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/taxi_order.model.dart';
import 'package:pwa/models/user.model.dart';
import 'package:pwa/models/vehicle_type.model.dart';
import 'package:pwa/requests/taxi.request.dart';
import 'package:pwa/services/auth.service.dart';
import 'package:pwa/utils/data.dart' show bookingId;
import 'package:pwa/view_models/home.vm.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CurrentOrderRequest extends TaxiRequest {
  _CurrentOrderRequest(this.status, this.body, {this.lastOrder});

  final int status;
  final Object? body;
  final Order? lastOrder;

  @override
  Future<Response> get(
    String url, {
    Map<String, dynamic>? queryParameters,
    bool includeHeaders = true,
  }) async {
    expect(url, Api.bookingCurrent);
    expect(includeHeaders, isTrue);
    return Response(
      requestOptions: RequestOptions(path: url),
      statusCode: status,
      data: body,
    );
  }

  @override
  Future<Order?> lastOrderRequest() async => lastOrder;
}

class _BookingSubmissionRequest extends TaxiRequest {
  final booking = Completer<ApiResponse>();
  Order? currentOrder;

  @override
  Future<ApiResponse> placeNewOrderRequest({
    required Map<String, dynamic> params,
  }) {
    expect(params['total'], 150);
    return booking.future;
  }

  @override
  Future<Order?> ongoingOrderRequest() async => currentOrder;
}

class _BookingFareHomeViewModel extends HomeViewModel {
  @override
  int? get providerPaymentId => 8;

  @override
  Future<void> startHandlingOngoingOrder({bool forceStop = false}) async {}

  @override
  Future<void> loadUIByOngoingOrderStatus({
    bool forceStop = false,
    bool forceRedraw = false,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  setUp(() => bookingId = 0);

  test('parses a valid current booking', () async {
    final request = _CurrentOrderRequest(200, {
      'order': {'id': 123, 'code': 'SYNTHETIC', 'status': 'preparing'},
    });
    final order = await request.ongoingOrderRequest();
    expect(order?.id, 123);
    expect(order?.status, 'preparing');
  });

  for (final status in [200, 500]) {
    test(
      'accepts the explicit no-booking response with HTTP $status',
      () async {
        final request = _CurrentOrderRequest(status, {'order': null});
        expect(await request.ongoingOrderRequest(), isNull);
      },
    );
  }

  final failures = [
    (500, {'message': 'Server error'}),
    (500, {'order': null, 'message': 'Server error'}),
    (503, {'message': 'Service unavailable'}),
    (408, {'message': 'Weak connection'}),
    (200, <String, dynamic>{}),
    (200, {'order': <String, dynamic>{}}),
  ];

  for (final (status, body) in failures) {
    test('keeps the active booking for HTTP $status with $body', () async {
      final order = Order(id: 123, code: 'SYNTHETIC', status: 'preparing');
      final vm = HomeViewModel()
        ..ongoingOrder = order
        ..taxiRequest = _CurrentOrderRequest(status, body);
      addTearDown(vm.dispose);

      await vm.getOngoingOrder(showSnack: true);

      expect(vm.ongoingOrder, same(order));
      expect(vm.busy(order), isFalse);
    });
  }

  test(
    'an initial request error does not report that no driver was found',
    () async {
      final vm = HomeViewModel()
        ..snackShown = false
        ..taxiRequest = _CurrentOrderRequest(500, {'message': 'Server error'});
      addTearDown(vm.dispose);

      await vm.getOngoingOrder(showSnack: true);

      expect(vm.ongoingOrder, isNull);
      expect(vm.snackShown, isFalse);
      expect(vm.busy(null), isFalse);
    },
  );

  test(
    'an explicitly empty response still handles a matching cancellation',
    () async {
      bookingId = 123;
      final vm = HomeViewModel()
        ..ongoingOrder = Order(id: 123, code: 'SYNTHETIC', status: 'preparing')
        ..taxiRequest = _CurrentOrderRequest(
          500,
          {'order': null},
          lastOrder: Order(
            id: 123,
            code: 'SYNTHETIC',
            status: 'cancelled',
            reason: 'rebook',
          ),
        );
      addTearDown(vm.dispose);

      await vm.getOngoingOrder();

      expect(vm.ongoingOrder, isNull);
      expect(bookingId, 0);
    },
  );

  test(
    'an explicitly empty response still restores a matching receipt',
    () async {
      final receipt = Order(
        id: 123,
        code: 'SYNTHETIC',
        status: 'delivered',
        total: 150,
        paymentMethodId: 1,
        taxiOrder: TaxiOrder(
          pickupAddress: 'Synthetic pickup',
          dropoffAddress: 'Synthetic drop-off',
        ),
      );
      bookingId = 123;
      final vm = HomeViewModel()
        ..ongoingOrder = Order(id: 123, code: 'SYNTHETIC', status: 'enroute')
        ..taxiRequest = _CurrentOrderRequest(
            500,
            {
              'order': null,
            },
            lastOrder: receipt);
      addTearDown(vm.dispose);

      await vm.getOngoingOrder();

      expect(vm.ongoingOrder, same(receipt));
      expect(vm.deliveredReceiptOrder, same(receipt));
    },
  );

  test('End Trip waits for the matching final fare from the backend', () async {
    bookingId = 123;
    final ongoing = Order(
      id: 123,
      code: 'SYNTHETIC',
      status: 'enroute',
      total: 120,
      paymentMethodId: 1,
      taxiOrder: TaxiOrder(
        pickupAddress: 'Synthetic pickup',
        dropoffAddress: 'Synthetic drop-off',
      ),
    );
    Order completedOrder(int id) => Order(
          id: id,
          code: 'SYNTHETIC',
          status: 'delivered',
          total: 150,
          paymentMethodId: 1,
          taxiOrder: ongoing.taxiOrder,
        );
    final vm = HomeViewModel()..ongoingOrder = ongoing;
    addTearDown(vm.dispose);

    for (final lastOrder in [ongoing, completedOrder(456)]) {
      vm.taxiRequest =
          _CurrentOrderRequest(200, {'order': null}, lastOrder: lastOrder);
      await vm.getOngoingOrder(signalReason: 'completed_status_detected');
      expect(vm.ongoingOrder, same(ongoing));
      expect(vm.shouldShowCompletedReceiptOverlay, isFalse);
    }

    final receipt = completedOrder(123);
    vm.taxiRequest =
        _CurrentOrderRequest(200, {'order': null}, lastOrder: receipt);
    await vm.getOngoingOrder(signalReason: 'completed_status_detected_delayed');

    expect(vm.completedReceiptOrder, same(receipt));
    expect(vm.shouldShowCompletedReceiptOverlay, isTrue);
    expect(vm.displayedCompletedReceiptFare, 150);
  });

  for (final isPartner in [false, true]) {
    test(
        'Home keeps the submitted fare until the driver is confirmed '
        '(partner: $isPartner)', () async {
      final savedUser = AuthService.currentUser;
      AuthService.currentUser = User(id: 7, isProvider: isPartner);
      addTearDown(() => AuthService.currentUser = savedUser);
      final request = _BookingSubmissionRequest();
      final vm = _BookingFareHomeViewModel()
        ..selectedVehicle = VehicleType(total: 100, partnerFee: 20)
        ..totalAmountNotifier.value = 150
        ..taxiRequest = request;
      addTearDown(vm.dispose);

      final submission = vm.placeNewOrder(manageLoading: false);
      vm.totalAmountNotifier.value = 120;
      expect(vm.displayedPreBookingFare, 150);

      Order order(int id, double total, {int? driverId}) => Order(
            id: id,
            code: 'SYNTHETIC-$id',
            status: 'pending',
            total: total,
            driverId: driverId,
            taxiOrder: TaxiOrder(partnerFee: isPartner ? 20 : null),
          );
      request.currentOrder = order(123, 120);
      request.booking.complete(ApiResponse(
        code: 200,
        message: 'Submitted',
        body: {
          'order': {'id': 123}
        },
      ));
      await submission;
      expect(vm.displayedPendingDriverOngoingOrderFare, 150);
      expect(vm.ongoingOrder?.total, 120);

      request.currentOrder = order(123, 140, driverId: 42);
      await vm.getOngoingOrder();
      expect(vm.displayedPendingDriverOngoingOrderFare, 140);

      request.currentOrder = order(124, 110);
      await vm.getOngoingOrder();
      expect(vm.displayedPendingDriverOngoingOrderFare, 110);
    });
  }
}
