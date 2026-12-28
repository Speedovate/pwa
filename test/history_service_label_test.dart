import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' show GetMaterialApp;
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/service_option.dart';
import 'package:pwa/view_models/home.vm.dart';
import 'package:pwa/widgets/order_list_item.widget.dart';

Order _order({String? bookingService, bool luggage = false, String dropoff = 'Market'}) => Order.fromJson({
      'id': 7040,
      'status': 'delivered',
      'total': 1500,
      'has_luggage': luggage,
      'taxi_order': {
        'pickup_address': 'San Manuel',
        'pickup_latitude': 9.7,
        'pickup_longitude': 118.7,
        'dropoff_address': dropoff,
        'dropoff_latitude': 9.8,
        'dropoff_longitude': 118.8,
        if (bookingService != null) 'trip_details': {'booking_service': bookingService},
      },
    });

void main() {
  test('each booking is named by its service', () {
    expect(ServiceOption.fromOrder(_order(bookingService: 'tour')).label, 'Tour');
    expect(isTourOrder(_order(bookingService: 'tour')), isTrue);
    expect(ServiceOption.fromOrder(_order(luggage: true)).label, 'Errand');
    expect(ServiceOption.fromOrder(_order(bookingService: 'eat_out')).label, 'Eat Out');
    expect(ServiceOption.fromOrder(_order()).label, 'Express');
    expect(isTourOrder(_order()), isFalse);
  });

  for (final (service, label, canRebook) in [('tour', 'Tour', false), (null, 'Express', true)]) {
    testWidgets('History shows "$label"; Rebook ${canRebook ? 'shown' : 'hidden'}', (tester) async {
      final home = HomeViewModel();
      addTearDown(home.dispose);
      await tester.pumpWidget(GetMaterialApp(
        home: Scaffold(body: OrderListItem(hvm: home, order: _order(bookingService: service), onTap: () {})),
      ));
      await tester.pump();
      expect(find.text(label), findsOneWidget);
      expect(find.text('7040'), findsOneWidget);
      expect(find.text('Rebook'), canRebook ? findsOneWidget : findsNothing);
      expect(find.text('Reverse'), canRebook ? findsOneWidget : findsNothing);
    });
  }
}
