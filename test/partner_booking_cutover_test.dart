import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/taxi_order.model.dart';
import 'package:pwa/models/user.model.dart';
import 'package:pwa/requests/load.request.dart';
import 'package:pwa/view_models/home.vm.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StubLoadRequest extends LoadRequest {
  Map<String, dynamic>? sent;
  @override
  Future<Response<dynamic>> get(String url,
      {Map<String, dynamic>? queryParameters,
      bool includeHeaders = true}) async {
    sent = queryParameters;
    return Response(
        requestOptions: RequestOptions(path: url),
        statusCode: 200,
        data: {
          'entries': [
            {'id': 11, 'payment_mode': 'load', 'type': 'pending_correction'}
          ],
          'pagination': {'current_page': 2, 'last_page': 3},
        });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('Guest uses gross SQL fare once even if Firestore fallback exists', () {
    final order = Order.fromJson({
      'id': 4,
      'total': '150.00',
      'markup_amount': 60,
      'taxi_order': {
        'partner_booking_type': 'guest',
        'partner_markup_amount': '30.00',
        'partner_markup_in_total': true
      }
    });
    expect(order.visiblePayableFare(fallbackMarkupAmount: 70), 150);
    expect(order.resolvedMarkupAmount, 30);
  });

  test('Staff total survives parsing and does not add a markup', () {
    final order = Order(
        total: 110,
        discount: 10,
        taxiOrder:
            TaxiOrder(partnerBookingType: 'staff', partnerMarkupAmount: 0));
    expect(order.visiblePayableFare(fallbackMarkupAmount: 30), 110);
    expect(order.appearsToBeProviderStaffFare, true);
  });

  test(
      'historical Guest uses its recorded markup and regular booking total is unchanged',
      () {
    final historic =
        Order(total: 120, markupAmount: 30, user: User(isProvider: true));
    expect(historic.visiblePayableFare(), 150);
    expect(Order(total: 117).visiblePayableFare(fallbackMarkupAmount: 90), 117);
  });

  test('home fare uses stored history after a partner is disabled', () {
    final vm = HomeViewModel();
    final historic =
        Order(total: 120, markupAmount: 30, user: User(isProvider: false));
    expect(vm.resolvedVisibleOrderFareForDisplay(historic), 150);
    expect(
        vm.resolvedVisibleOrderFareForDisplay(
            Order(total: 170, user: User(isProvider: true))),
        170);
  });

  test(
      'history request sends Load filter and page without dropping entry metadata',
      () async {
    final stub = StubLoadRequest();
    final response =
        await stub.bookingMarkup(page: 2, perPage: 10, paymentMode: 'load');
    expect(stub.sent, {'page': 2, 'per_page': 10, 'payment_mode': 'load'});
    expect(response['entries'][0]['type'], 'pending_correction');
    expect(response['pagination']['last_page'], 3);
  });

  test('zero partner fee is still a backend snapshot', () {
    final order = Order(
        total: 100, markupAmount: 30, taxiOrder: TaxiOrder(partnerFee: 0));
    expect(order.usesBackendPartnerFare, true);
    expect(order.resolvedMarkupAmount, 0);
  });

  test('an old regular order stays regular when the client is now a partner',
      () {
    final order = Order(
        total: 100,
        discount: 0,
        user: User(isProvider: true),
        includesRideCover: false,
        includesShowerCap: false);
    expect(order.isProviderBooking, false);
  });

  test('an old Staff order stays Staff after the partner is deactivated', () {
    final order = Order(
        total: 100,
        discount: 20,
        user: User(isProvider: false),
        couponCode: 'STAFF',
        includesRideCover: true,
        includesShowerCap: true);
    expect(order.appearsToBeProviderStaffFare, true);
  });

  test(
      'legacy type and payment method round trip without marking fare as backend',
      () {
    final historical = Order.fromJson({
      'total': '120',
      'payment_method_id': 7,
      'payment_method': {'slug': 'cash'},
      'taxi_order': {
        'legacy_partner_booking_type': 'guest',
        'includes_ride_cover': true,
        'includes_shower_cap': true,
        'partner_markup_amount': '30'
      },
      'user': {'is_provider': false},
    });
    final restored = Order.fromJson(historical.toJson());
    expect(restored.usesBackendPartnerFare, false);
    expect(restored.appearsToBeProviderGuestFare, true);
    expect(restored.resolvedMarkupAmount, 30);
    expect(restored.needsLegacyFareMetadata, false);
    expect(restored.paymentLabel, 'Cash');
  });

  test('only an unpriced historical ride can consult legacy fare metadata', () {
    final guest = Order(
        total: 120, taxiOrder: TaxiOrder(legacyPartnerBookingType: 'guest'));
    final staff = Order(
        total: 110, taxiOrder: TaxiOrder(legacyPartnerBookingType: 'staff'));
    expect(guest.needsLegacyFareMetadata, true);
    expect(staff.needsLegacyFareMetadata, false);
    expect(
        Order(total: 100, user: User(isProvider: true)).needsLegacyFareMetadata,
        false);
    expect(
        Order(total: 150, taxiOrder: TaxiOrder(partnerFee: 20))
            .needsLegacyFareMetadata,
        false);
  });

  test('a confirmed regular booking ignores legacy partner hints', () {
    final ride = Order.fromJson({
      'total': '120',
      'discount': 10,
      'coupon_code': 'STAFF',
      'taxi_order': {
        'legacy_partner_booking_type': null,
        'includes_ride_cover': true,
        'includes_shower_cap': true
      },
      'user': {'is_provider': true},
    });
    expect(ride.needsLegacyFareMetadata, false);
    expect(ride.isProviderBooking, false);
    expect(ride.visiblePayableFare(fallbackMarkupAmount: 30), 120);
  });
}
