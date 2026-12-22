import 'package:flutter/material.dart';
import 'package:pwa/constants/strings.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/utils/functions.dart';
import 'package:pwa/view_models/tour.vm.dart';
import 'package:pwa/views/tour/tour_itinerary.view.dart';
import 'package:pwa/views/tour/tour_spot_details.view.dart';
import 'package:pwa/widgets/branded_circular_loader.widget.dart';
import 'package:pwa/widgets/button.widget.dart';
import 'package:pwa/widgets/tour/tour_spot_card.widget.dart';
import 'package:stacked/stacked.dart';

const _navy = Color(0xFF030744);

/// Tour step 1: pick the spots to visit.
class TourSpotsView extends StatelessWidget {
  const TourSpotsView({super.key, this.onBooked, this.viewModel});

  /// Passed to the itinerary: opens the trip once a driver accepts the tour.
  final VoidCallback? onBooked;

  /// For tests; the app lets the view make its own.
  final TourViewModel? viewModel;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<TourViewModel>.reactive(
      viewModelBuilder: () => viewModel ?? TourViewModel(),
      disposeViewModel: viewModel == null,
      onViewModelReady: (vm) => vm.load(),
      builder: (context, vm, _) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: _navy,
          elevation: 0,
          title: const Text('Tour', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        body: SafeArea(child: _body(context, vm)),
        bottomNavigationBar: _SelectionBar(vm: vm, onBooked: onBooked),
      ),
    );
  }

  Widget _body(BuildContext context, TourViewModel vm) {
    if (vm.isBusy && vm.spots.isEmpty) {
      return const Center(child: BrandedCircularLoader(loaderSize: 80, ringSize: 100));
    }
    if (vm.loadError != null && vm.spots.isEmpty) {
      return _Message(
        icon: Icons.cloud_off_rounded,
        text: vm.loadError!,
        action: ('Try again', vm.load),
      );
    }
    if (vm.spots.isEmpty) {
      return _Message(
        icon: Icons.landscape_outlined,
        text: 'No tour spots yet. Please check again soon.',
        action: ('Refresh', vm.load),
      );
    }
    return RefreshIndicator(
      onRefresh: vm.load,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.extentAfter < 300) vm.loadMore();
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: vm.spots.length + 2,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == 0) return _Intro(maxSpots: vm.maxSpots);
            if (index > vm.spots.length) {
              return vm.loadingMore
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : const SizedBox.shrink();
            }
            final spot = vm.spots[index - 1];
            return ValueListenableBuilder<List<int>>(
              valueListenable: vm.selected,
              builder: (context, selected, _) => TourSpotCard(
                spot: spot,
                selected: selected.contains(spot.id),
                onTap: () => _openDetails(context, vm, spot),
                onToggle: spot.closedToday ? null : () => _toggle(context, vm, spot),
              ),
            );
          },
        ),
      ),
    );
  }

  static void _toggle(BuildContext context, TourViewModel vm, TourSpot spot) {
    final message = vm.toggle(spot);
    if (message != null) showError(message, context: context);
  }

  static void _openDetails(BuildContext context, TourViewModel vm, TourSpot spot) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TourSpotDetailsView(
          spot: spot,
          request: vm.request,
          selected: vm.selected,
          onToggle: (spot) => vm.toggle(spot),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.maxSpots});

  final int maxSpots;

  @override
  Widget build(BuildContext context) {
    final settings = AppStrings.homeSettingsObject;
    final hours = int.tryParse('${settings?['tour_package_hours']}');
    final price = double.tryParse('${settings?['tour_price']}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pick the places you want to visit (up to $maxSpots). '
            'Your driver takes you to each one.',
            style: TextStyle(color: _navy.withValues(alpha: 0.75), fontSize: 13, height: 1.35),
          ),
          if (hours != null && hours > 0) ...[
            const SizedBox(height: 6),
            Text(
              price == null || price <= 0
                  ? '$hours-hour tour package'
                  : '$hours-hour tour package · ₱${price.toStringAsFixed(2)}',
              style: const TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

/// "2 spots picked" + Next. Hidden until a spot is picked; rebuilds only itself.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.vm, this.onBooked});

  final TourViewModel vm;
  final VoidCallback? onBooked;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<int>>(
      valueListenable: vm.selected,
      builder: (context, selected, _) {
        if (selected.isEmpty) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: _navy.withValues(alpha: 0.1))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${selected.length} of ${vm.maxSpots} spots picked',
                    style: const TextStyle(color: _navy, fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: ActionButton(
                    height: 44,
                    borderRadius: 1000,
                    text: 'Next',
                    onTap: () => _openItinerary(context, selected),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openItinerary(BuildContext context, List<int> selected) {
    final byId = {for (final spot in vm.spots) spot.id: spot};
    final spots = [for (final id in selected) if (byId[id] != null) byId[id]!];
    if (spots.isEmpty) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => TourItineraryView(spots: spots, onBooked: onBooked)),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, required this.action});

  final IconData icon;
  final String text;
  final (String, Future<void> Function()) action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: _navy.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: _navy)),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: ActionButton(height: 40, borderRadius: 1000, text: action.$1, onTap: action.$2),
            ),
          ],
        ),
      ),
    );
  }
}
