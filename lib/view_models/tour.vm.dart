import 'package:flutter/foundation.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/requests/tour.request.dart';
import 'package:stacked/stacked.dart';

/// Tour spot list and the customer's picked spots (in the order they were picked).
class TourViewModel extends BaseViewModel {
  TourViewModel({TourRequest? request, int? maxSpots})
      : request = request ?? TourRequest(),
        maxSpots = maxSpots ?? tourMaxSpots();

  final TourRequest request;
  final int maxSpots;
  final List<TourSpot> spots = [];

  /// Picked spot ids. Cards listen to this, so picking a spot rebuilds only the cards.
  final ValueNotifier<List<int>> selected = ValueNotifier(const []);
  String? loadError;
  bool hasMore = false;
  bool loadingMore = false;
  int _page = 1;

  Future<void> load() async {
    setBusy(true);
    loadError = null;
    try {
      final result = await request.spots();
      spots
        ..clear()
        ..addAll(result.spots);
      hasMore = result.hasMore;
      _page = 1;
      _dropUnavailableSelections();
    } catch (e) {
      loadError = e.toString();
    }
    setBusy(false);
  }

  Future<void> loadMore() async {
    if (!hasMore || loadingMore || isBusy) return;
    loadingMore = true;
    notifyListeners();
    try {
      final result = await request.spots(page: _page + 1);
      final known = spots.map((spot) => spot.id).toSet();
      spots.addAll(result.spots.where((spot) => !known.contains(spot.id)));
      hasMore = result.hasMore;
      _page++;
    } catch (_) {
      hasMore = false;
    }
    loadingMore = false;
    notifyListeners();
  }

  bool isSelected(int id) => selected.value.contains(id);

  /// Adds or removes a spot. Returns a message when it can't be added.
  String? toggle(TourSpot spot) {
    final current = selected.value;
    if (current.contains(spot.id)) {
      selected.value = [...current]..remove(spot.id);
      return null;
    }
    if (spot.closedToday) return '${spot.name} is closed today.';
    if (current.length >= maxSpots) {
      return 'You can pick up to $maxSpots spots for one tour.';
    }
    selected.value = [...current, spot.id];
    return null;
  }

  /// After a refresh, drop picks that are gone or closed today.
  void _dropUnavailableSelections() {
    final open = {for (final spot in spots) if (!spot.closedToday) spot.id};
    final kept = selected.value.where(open.contains).toList();
    if (kept.length != selected.value.length) selected.value = kept;
  }

  @override
  void dispose() {
    selected.dispose();
    super.dispose();
  }
}
