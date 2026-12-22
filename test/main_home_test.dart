import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:pwa/constants/strings.dart';
import 'package:pwa/models/home_service.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/view_models/main_home.vm.dart';
import 'package:pwa/views/main_home.view.dart';
import 'package:pwa/widgets/home/service_tile.widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// No server calls: the trip, history and balance loads do nothing.
class _OfflineMainHomeViewModel extends MainHomeViewModel {
  @override
  Future<Order?> loadOngoingOrder() async => null;

  @override
  Future<void> refreshBalance() async {}

  @override
  Future<void> refreshSettings() async {}
}

Map<String, dynamic> _service(String key, String status, int sort, {String? badge}) =>
    {'key': key, 'label': key[0].toUpperCase() + key.substring(1), 'status': status, 'badge': badge, 'sort': sort};

Order _order(String status, String dropoff, {String service = 'express', double? lat = 9.7}) =>
    Order.fromJson({
      'id': 1,
      'status': status,
      'taxi_order': {
        'dropoff_address': dropoff,
        'dropoff_latitude': lat,
        'dropoff_longitude': 118.7,
        'trip_details': {'booking_service': service},
      },
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => AppStrings.homeSettingsObject = null);

  group('HomeService.listFrom', () {
    test('missing, empty or broken list → Tricycle only', () {
      for (final settings in [null, {}, {'services': 'x'}, {'services': []}, {'services': [_service('ride', 'soon', 3)]}]) {
        expect(HomeService.listFrom(settings).map((s) => s.key), ['tricycle'], reason: '$settings');
      }
    });

    test('live first, SOON last, each by sort; unknown and off skipped', () {
      final list = HomeService.listFrom({
        'services': [
          _service('delivery', 'soon', 4),
          _service('ride', 'soon', 3),
          _service('tour', 'live', 2, badge: 'NEW'),
          _service('tricycle', 'live', 1),
          _service('spaceship', 'live', 0),
          _service('errand', 'off', 5),
          _service('tricycle', 'live', 9),
        ],
      }, tourEnabled: true);
      expect(list.map((s) => s.key), ['tricycle', 'tour', 'ride', 'delivery']);
      expect(list.map((s) => s.badgeLabel), [null, 'NEW', 'SOON', 'SOON']);
    });

    test('Tour needs tour_enabled; review mode shows Tricycle only', () {
      final settings = {
        'services': [_service('tricycle', 'live', 1), _service('tour', 'live', 2)],
      };
      expect(HomeService.listFrom(settings).map((s) => s.key), ['tricycle']);
      expect(HomeService.listFrom(settings, tourEnabled: true, reviewMode: true).map((s) => s.key), ['tricycle']);
    });
  });

  group('MainHomeViewModel', () {
    test('a trip is in progress until it is finished or cancelled', () {
      expect(MainHomeViewModel.isInProgress(null), isFalse);
      for (final status in ['pending', 'preparing', 'ready', 'enroute']) {
        expect(MainHomeViewModel.isInProgress(_order(status, 'x')), isTrue, reason: status);
      }
      for (final status in ['delivered', 'completed', 'successful', 'cancelled', 'failed']) {
        expect(MainHomeViewModel.isInProgress(_order(status, 'x')), isFalse, reason: status);
      }
    });
  });

  group('MainHomeView', () {
    Future<void> pumpHome(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(GetMaterialApp(home: MainHomeView(viewModel: _OfflineMainHomeViewModel())));
      await tester.pumpAndSettle();
    }

    testWidgets('no service list: Tricycle only, no Tour banner', (tester) async {
      await pumpHome(tester);
      expect(find.text('What do you need today?'), findsOneWidget);
      expect(find.text('Where to go?'), findsOneWidget);
      expect(find.byType(ServiceTile), findsOneWidget);
      expect(find.text('Tricycle'), findsOneWidget);
      expect(find.text('NEW · TOUR'), findsNothing);
    });

    testWidgets('services from settings, Tour banner, SOON says coming soon', (tester) async {
      AppStrings.homeSettingsObject = {
        'tour_enabled': true,
        'tour_package_hours': 5,
        'tour_price': 2800,
        'services': [
          _service('tricycle', 'live', 1),
          _service('tour', 'live', 2, badge: 'NEW'),
          _service('ride', 'soon', 3),
        ],
      };
      await pumpHome(tester);
      expect(find.byType(ServiceTile), findsNWidgets(3));
      expect(find.text('NEW'), findsOneWidget);
      expect(find.text('SOON'), findsOneWidget);
      expect(find.text('See the city in 5 hours'), findsOneWidget);
      expect(find.text('Your own driver, your own spots. ₱2,800'), findsOneWidget);

      await tester.tap(find.text('Ride'));
      await tester.pump();
      expect(find.text('Ride is coming soon.'), findsOneWidget);
    });

    testWidgets('fits a small phone (360 px) without overflow', (tester) async {
      AppStrings.homeSettingsObject = {
        'tour_enabled': true,
        'services': [
          for (final (i, key) in ['tricycle', 'tour', 'ride', 'delivery', 'errand', 'eat_out'].indexed)
            _service(key, i < 2 ? 'live' : 'soon', i),
        ],
      };
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(GetMaterialApp(home: MainHomeView(viewModel: _OfflineMainHomeViewModel())));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceTile), findsNWidgets(6));
      expect(tester.takeException(), isNull);
    });
  });
}
