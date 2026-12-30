import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:pwa/constants/strings.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/models/user.model.dart';
import 'package:pwa/requests/tour.request.dart';
import 'package:pwa/services/auth.service.dart';
import 'package:pwa/view_models/tour.vm.dart';
import 'package:pwa/views/services.view.dart';
import 'package:pwa/views/tour/tour_itinerary.view.dart';
import 'package:pwa/views/tour/tour_spots.view.dart';
import 'package:pwa/widgets/tour/tour_spot_card.widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serves spots from memory: tests never call the server.
class _FakeTourRequest extends TourRequest {
  _FakeTourRequest(this.pages);

  final List<List<TourSpot>> pages;
  int calls = 0;

  @override
  Future<({List<TourSpot> spots, bool hasMore})> spots({int page = 1}) async {
    calls++;
    return (spots: pages[page - 1], hasMore: page < pages.length);
  }

  @override
  Future<TourSpot> spot(int id) async =>
      pages.expand((page) => page).firstWhere((spot) => spot.id == id);
}

TourSpot _spot(int id, {bool closed = false}) => TourSpot.fromJson({
      'id': id,
      'name': 'Spot $id',
      'short_description': 'About spot $id',
      'open_now': !closed,
      'today': closed
          ? {'closed': true, 'all_day': false, 'hours': [], 'label': 'Closed'}
          : {'closed': false, 'all_day': false, 'label': '8:00 AM – 5:00 PM'},
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => AppStrings.homeSettingsObject = null);

  group('TourSpot.fromJson', () {
    test('reads the list and details fields', () {
      final spot = TourSpot.fromJson({
        'id': '7',
        'name': 'Baker\'s Hill',
        'latitude': '9.77',
        'longitude': 118.74,
        'cover': 'https://example.invalid/cover.jpg',
        'open_now': false,
        'today': {'closed': false, 'all_day': false, 'label': '8:00 AM – 6:00 PM'},
        'description': 'Gardens and a bakery.',
        'gallery': ['https://example.invalid/cover.jpg', 'https://example.invalid/g1.jpg', null],
        'weekly_hours': [
          {'day': 'Monday', 'closed': true, 'all_day': false, 'label': 'Closed'},
          {'day': 'Tuesday', 'closed': false, 'all_day': true, 'label': 'Open 24 hours'},
        ],
        'special_dates': [
          {'date': '2026-12-25', 'closed': true, 'all_day': false, 'label': 'Closed'},
        ],
      });
      expect(spot.id, 7);
      expect(spot.latitude, 9.77);
      expect(spot.openNow, isFalse);
      expect(spot.closedToday, isFalse);
      expect(spot.today.label, '8:00 AM – 6:00 PM');
      expect(spot.images, ['https://example.invalid/cover.jpg', 'https://example.invalid/g1.jpg']);
      expect(spot.weeklyHours.map((d) => d.day), ['Monday', 'Tuesday']);
      expect(spot.weeklyHours.first.hours.closed, isTrue);
      expect(spot.specialDates.single.day, '2026-12-25');
    });

    test('missing fields fall back to open, no images', () {
      final spot = TourSpot.fromJson({'id': 1, 'name': 'X', 'cover': null});
      expect(spot.openNow, isTrue);
      expect(spot.closedToday, isFalse);
      expect(spot.images, isEmpty);
    });
  });

  group('Tour settings', () {
    test('max spots comes from home settings, default 8', () {
      expect(tourMaxSpots(), 8);
      AppStrings.homeSettingsObject = {'tour_max_spots': '3'};
      expect(tourMaxSpots(), 3);
    });
  });

  group('TourViewModel', () {
    test('picks spots in order, refuses closed spots and the max', () {
      final vm = TourViewModel(request: _FakeTourRequest([[]]), maxSpots: 2);
      expect(vm.toggle(_spot(1)), isNull);
      expect(vm.toggle(_spot(9, closed: true)), 'Spot 9 is closed today.');
      expect(vm.toggle(_spot(2)), isNull);
      expect(vm.toggle(_spot(3)), 'You can pick up to 2 spots for one tour.');
      expect(vm.selected.value, [1, 2]);
      expect(vm.toggle(_spot(1)), isNull);
      expect(vm.selected.value, [2]);
    });

    test('loads pages and drops picks that are gone or closed after a refresh', () async {
      final request = _FakeTourRequest([
        [_spot(1), _spot(2)],
        [_spot(3)],
      ]);
      final vm = TourViewModel(request: request, maxSpots: 8);
      await vm.load();
      expect(vm.hasMore, isTrue);
      await vm.loadMore();
      expect(vm.spots.map((s) => s.id), [1, 2, 3]);
      expect(vm.hasMore, isFalse);

      vm.toggle(vm.spots[0]);
      vm.toggle(vm.spots[1]);
      request.pages[0] = [_spot(1, closed: true)];
      await vm.load();
      expect(vm.selected.value, isEmpty);
    });
  });

  for (final (settings, shown, hidden) in [
    (null, 'Explore', 'Tour'),
    ({'tour_enabled': false}, 'Explore', 'Tour'),
    ({'tour_enabled': true}, 'Tour', 'Explore'),
  ]) {
    testWidgets('More Services with $settings shows $shown, not $hidden', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      AppStrings.homeSettingsObject = settings;
      await tester.pumpWidget(const GetMaterialApp(home: ServicesView()));
      await tester.pumpAndSettle();
      for (final label in ['Express', 'Errand', 'Eat Out', shown]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text(hidden), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  test('a partner sees Tour only when partners can book tours', () {
    addTearDown(() => AuthService.currentUser = null);
    AuthService.currentUser = User(id: 1, isProvider: true);
    AppStrings.homeSettingsObject = {'tour_enabled': true};
    expect(tourEnabled(), isFalse);
    AppStrings.homeSettingsObject = {'tour_enabled': true, 'tour_partner_enabled': true};
    expect(tourEnabled(), isTrue);
    AppStrings.homeSettingsObject = {'tour_enabled': false, 'tour_partner_enabled': true};
    expect(tourEnabled(), isFalse);
  });

  testWidgets('tapping Tour closes More Services with Tour picked; the map never books it', (tester) async {
    AppStrings.homeSettingsObject = {'tour_enabled': true};
    ServicesSelection? selection;
    await tester.pumpWidget(GetMaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => selection = await Navigator.of(context).push<ServicesSelection>(
            MaterialPageRoute(builder: (_) => const ServicesView()),
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tour'));
    await tester.pumpAndSettle();
    expect(selection, (service: ServiceOption.tour, dropoff: null));
    expect(ServiceOption.tour.canBook, isFalse);
  });

  testWidgets('spot list: closed spot greyed out without Add; picking shows the bar', (tester) async {
    final vm = TourViewModel(
      request: _FakeTourRequest([
        [_spot(1), _spot(2, closed: true)],
      ]),
      maxSpots: 8,
    );
    await tester.pumpWidget(MaterialApp(home: TourSpotsView(viewModel: vm)));
    await tester.pumpAndSettle();

    expect(find.byType(TourSpotCard), findsNWidgets(2));
    expect(find.text('Closed today'), findsOneWidget);
    final closedCard = tester.widget<TourSpotCard>(find.byType(TourSpotCard).last);
    expect(closedCard.onToggle, isNull);
    expect(find.bySemanticsLabel('Add Spot 2'), findsNothing);
    expect(
      tester.widget<Opacity>(find.ancestor(of: find.text('Spot 2'), matching: find.byType(Opacity)).first).opacity,
      0.5,
    );

    expect(find.textContaining('picked'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Add Spot 1'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 8 spots picked'), findsOneWidget);
    expect(vm.selected.value, [1]);

    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(TourItineraryView), findsOneWidget);
    expect(tester.widget<TourItineraryView>(find.byType(TourItineraryView)).spots.map((s) => s.id), [1]);
    vm.dispose();
  });
}
