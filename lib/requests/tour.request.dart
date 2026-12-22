import 'package:pwa/constants/api.dart';
import 'package:pwa/models/address.model.dart';
import 'package:pwa/models/api_response.model.dart';
import 'package:pwa/models/tour_route.model.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/services/http.service.dart';

class TourRequest extends HttpService {
  /// Active spots, 20 a page. `hasMore` is true when there is another page.
  Future<({List<TourSpot> spots, bool hasMore})> spots({int page = 1}) async {
    final response = ApiResponse.fromResponse(
      await get(Api.tours, queryParameters: {'page': page}),
    );
    if (!response.allGood) throw response.message;
    final meta = response.body is Map ? response.body['meta'] : null;
    final current = int.tryParse('${meta is Map ? meta['current_page'] : ''}') ?? page;
    final last = int.tryParse('${meta is Map ? meta['last_page'] : ''}') ?? current;
    return (
      spots: [
        for (final row in response.data)
          if (row is Map<String, dynamic>) TourSpot.fromJson(row),
      ],
      hasMore: current < last,
    );
  }

  /// One spot with its gallery, full description and hours.
  Future<TourSpot> spot(int id) async {
    final response = ApiResponse.fromResponse(await get('${Api.tours}/$id'));
    if (!response.allGood) throw response.message;
    final data = response.body is Map ? response.body['data'] : null;
    if (data is! Map<String, dynamic>) throw 'This spot is not available.';
    return TourSpot.fromJson(data);
  }

  /// The itinerary for these spots in this order (legs, totals, price, warnings), ending at
  /// [dropoff] (null: back at the pickup).
  Future<TourRoute> route(Address pickup, List<int> spotIds, {Address? dropoff}) =>
      _route(Api.tourRoute, pickup, spotIds, dropoff);

  /// The same spots in the order with the least travel time, ending near the drop-off.
  Future<TourRoute> bestOrder(Address pickup, List<int> spotIds, {Address? dropoff}) =>
      _route(Api.tourBestOrder, pickup, spotIds, dropoff);

  Future<TourRoute> _route(String url, Address pickup, List<int> spotIds, Address? dropoff) async {
    final response = ApiResponse.fromResponse(
      await get(url, queryParameters: {
        'pickup': '${pickup.coordinates.latitude},${pickup.coordinates.longitude}',
        if (dropoff != null) 'dropoff': '${dropoff.coordinates.latitude},${dropoff.coordinates.longitude}',
        'spots[]': spotIds,
      }),
    );
    if (!response.allGood) throw _message(response);
    final data = response.body is Map ? response.body['data'] : null;
    if (data is! Map) throw 'Could not load the route. Please try again.';
    return TourRoute.fromJson(data);
  }

  /// POST /tour/book. The server sets the price; returns the new booking's id and code.
  /// Without [dropoff] the tour ends back at the pickup.
  Future<({int id, String? code})> book({
    required Address pickup,
    required List<int> spotIds,
    required int paymentMethodId,
    Address? dropoff,
  }) async {
    final response = ApiResponse.fromResponse(await post(Api.tourBook, {
      'pickup': {
        'lat': pickup.coordinates.latitude,
        'lng': pickup.coordinates.longitude,
        'address': pickup.addressLine ?? '${pickup.coordinates.latitude},${pickup.coordinates.longitude}',
      },
      if (dropoff != null)
        'dropoff': {
          'lat': dropoff.coordinates.latitude,
          'lng': dropoff.coordinates.longitude,
          'address': dropoff.addressLine ?? '${dropoff.coordinates.latitude},${dropoff.coordinates.longitude}',
        },
      'spots': spotIds,
      'payment_method_id': paymentMethodId,
    }));
    if (!response.allGood) throw _message(response);
    final order = response.body is Map ? response.body['order'] : null;
    final id = order is Map ? int.tryParse('${order['id']}') : null;
    if (id == null) throw 'Booking failed. Please try again.';
    final code = order is Map ? order['code']?.toString() : null;
    return (id: id, code: code);
  }

  /// Laravel validation (422) puts the useful text in "errors"; show the first one.
  static String _message(ApiResponse response) {
    final errors = response.body is Map ? response.body['errors'] : null;
    if (errors is Map) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    return response.message;
  }
}
