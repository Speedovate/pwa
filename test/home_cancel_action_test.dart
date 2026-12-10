import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/view_models/home.vm.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  late HomeViewModel vm;

  setUp(() {
    vm = HomeViewModel()
      ..ongoingOrder = Order(
        id: 123,
        code: 'PICKUP',
        status: 'preparing',
        driverId: 456,
        createdAt: DateTime.now().subtract(const Duration(minutes: 6)),
      );
    addTearDown(vm.dispose);
  });

  test('going to pickup routes Cancel to support after a driver chat', () {
    vm.dvrMessage = 'Going to pickup';

    expect(vm.shouldShowActiveCancelAction, isFalse);
  });

  test('going to pickup allows direct cancellation after the wait', () {
    expect(vm.shouldShowActiveCancelAction, isTrue);
  });

  test('going to pickup routes Cancel to support while waiting', () {
    vm.ongoingOrder!.createdAt = DateTime.now();

    expect(vm.shouldShowActiveCancelAction, isFalse);
  });

  test('an accepted request allows direct cancellation after a driver chat',
      () {
    vm.dvrMessage = 'Your cancel request has been accepted';
    vm.cancelRequestStatus = 'accepted';

    expect(vm.shouldShowActiveCancelAction, isTrue);
  });

  test('going to drop-off routes the home action to support', () {
    vm.ongoingOrder!.status = 'enroute';
    vm.cancelRequestStatus = 'accepted';

    expect(vm.shouldShowActiveCancelAction, isFalse);
  });
}
