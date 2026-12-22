import 'dart:convert';

import 'package:pwa/constants/strings.dart';
import 'package:pwa/models/home_service.dart';
import 'package:pwa/models/order.model.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/requests/load.request.dart';
import 'package:pwa/requests/settings.request.dart';
import 'package:pwa/requests/taxi.request.dart';
import 'package:pwa/services/auth.service.dart';
import 'package:pwa/utils/data.dart';
import 'package:stacked/stacked.dart';

/// The new home page: services, trip in progress, Load balance.
class MainHomeViewModel extends BaseViewModel {
  MainHomeViewModel({
    TaxiRequest? taxiRequest,
    LoadRequest? loadRequest,
    SettingsRequest? settingsRequest,
  })  : _taxiRequest = taxiRequest ?? TaxiRequest(),
        _loadRequest = loadRequest ?? LoadRequest(),
        _settingsRequest = settingsRequest ?? SettingsRequest();

  final TaxiRequest _taxiRequest;
  final LoadRequest _loadRequest;
  final SettingsRequest _settingsRequest;

  Order? ongoingOrder;

  /// Services from home settings (live first, SOON last; Tricycle when missing).
  List<HomeService> get services => HomeService.listFrom(
        AppStrings.homeSettingsObject,
        reviewMode: AuthService.inReviewMode(),
        tourEnabled: tourEnabled(),
      );

  bool get showTourBanner => services.any((s) => s.key == 'tour' && !s.isSoon);

  static const _finished = {'delivered', 'completed', 'successful', 'cancelled', 'failed'};

  static bool isInProgress(Order? order) =>
      order != null && !_finished.contains((order.status ?? '').trim().toLowerCase());

  /// The trip in progress, if any. Errors count as none (the map screen checks again).
  Future<Order?> loadOngoingOrder() async {
    if (!AuthService.isLoggedIn()) {
      ongoingOrder = null;
      return null;
    }
    try {
      final order = await _taxiRequest.ongoingOrderRequest();
      ongoingOrder = isInProgress(order) ? order : null;
    } catch (_) {
      ongoingOrder = null;
    }
    notifyListeners();
    return ongoingOrder;
  }

  /// Fresh home settings, so admin changes to the services (or Tour) show
  /// without waiting for the app's config-version reload. Errors keep the saved copy.
  Future<void> refreshSettings() async {
    try {
      final response = await _settingsRequest.homeSettingsRequest();
      if (!response.allGood) return;
      await AppStrings.saveHomeSettingsToStorage(jsonEncode(response.body));
      await AppStrings.getHomeSettingsFromStorage();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshBalance() async {
    if (!AuthService.isLoggedIn() || AuthService.inReviewMode()) return;
    final request = beginBalanceRequest();
    try {
      publishBalance(request, await _loadRequest.loadBalanceRequest());
    } catch (_) {}
  }
}
