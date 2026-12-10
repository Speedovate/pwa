import 'package:pwa/utils/data.dart';
import 'package:stacked/stacked.dart';
import 'package:pwa/models/order.model.dart';

class DetailsViewModel extends BaseViewModel {
  Map<String, dynamic>? orderData;

  Future<void> initialise(Order order) async {
    orderData = null;
    if (!order.needsLegacyFareMetadata) {
      notifyListeners();
      return;
    }

    setBusy(true);
    try {
      final snapshot = await fbStore.collection("orders").doc(order.code).get();
      orderData = snapshot.data();
    } catch (_) {
      // Keep the saved booking visible when legacy metadata is unavailable.
    } finally {
      setBusy(false);
    }
  }
}
