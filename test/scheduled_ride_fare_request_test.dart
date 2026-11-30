import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pwa/constants/api.dart';
import 'package:pwa/models/address.model.dart';
import 'package:pwa/models/coordinates.model.dart';
import 'package:pwa/requests/taxi.request.dart';
import 'package:rx_shared_preferences/rx_shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('Scheduled fare sends Manila fields with locale data uninitialized',
      () async {
    final taxi = TaxiRequest();
    addTearDown(() => taxi.dio.close(force: true));
    late RequestOptions request;
    taxi.dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        request = options;
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'data': [
              {'id': 3, 'pricing_profile_id': 19, 'total': 85.5},
            ],
          },
        ));
      },
    ));

    final pickupAt = DateTime.utc(2026, 11, 28, 0, 1, 5);
    final quote = await Intl.withLocale(
      'fil_PH',
      () => taxi.scheduledRideFareRequest(
        pickup: Address(coordinates: Coordinates(9.74, 118.73)),
        dropoff: Address(coordinates: Coordinates(9.75, 118.74)),
        vehicleTypeId: 3,
        pickupAt: pickupAt,
      ),
    );

    expect(request.method, 'GET');
    expect(request.uri.path, endsWith(Api.bookingPricing));
    expect(request.uri.queryParameters, {
      'booking_mode': 'scheduled',
      'vehicle_type_id': '3',
      'pickup': '9.74,118.73',
      'dropoff': '9.75,118.74',
      'pickup_date': '2026-11-28',
      'pickup_time': '00:01:05',
    });
    expect(quote, (pricingProfileId: 19, subTotal: 85.5));
  });
}
