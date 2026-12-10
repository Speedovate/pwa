import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/user.model.dart';

void main() {
  test('booking user keeps official and device coordinates separate', () {
    final order = Order.fromJson({
      'id': 1,
      'user': {
        'id': 2,
        'lat': 9.123,
        'lng': 118.456,
        'partner_lat': '0.0000000',
        'partner_lng': 118.7524321,
      },
    });

    final user = User.fromJson(order.user!.toJson());
    expect(user.lat, 9.123);
    expect(user.lng, 118.456);
    expect(user.partnerLat, 0);
    expect(user.partnerLng, 118.7524321);
  });

  test('legacy user payload never infers official coordinates from GPS', () {
    final user = User.fromJson({'lat': 9.123, 'lng': 118.456});

    expect(user.partnerLat, isNull);
    expect(user.partnerLng, isNull);
    expect(user.lat, 9.123);
    expect(user.lng, 118.456);
  });
}
