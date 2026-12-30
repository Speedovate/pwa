import 'package:flutter/material.dart';
import 'package:get/get.dart' show Get, GetNavigation;
import 'package:intl/intl.dart';
import 'package:pwa/models/tour_route.model.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/services/alert.service.dart';
import 'package:pwa/utils/data.dart';
import 'package:pwa/utils/functions.dart';
import 'package:pwa/view_models/tour_itinerary.vm.dart';
import 'package:pwa/views/map.view.dart';
import 'package:pwa/widgets/branded_circular_loader.widget.dart';
import 'package:pwa/widgets/button.widget.dart';
import 'package:pwa/widgets/shimmer.widget.dart';
import 'package:pwa/widgets/tour/tour_dropoff_card.widget.dart';
import 'package:pwa/widgets/tour/tour_leg_row.widget.dart';
import 'package:pwa/widgets/tour/tour_searching_bar.widget.dart';
import 'package:pwa/widgets/tour/tour_stop_card.widget.dart';
import 'package:pwa/widgets/tour/tour_stop_row.widget.dart';
import 'package:pwa/widgets/tour/tour_time_summary.widget.dart';
import 'package:pwa/widgets/tour/tour_warning_note.widget.dart';
import 'package:stacked/stacked.dart';

const _navy = Color(0xFF030744);
const _blue = Color(0xFF007BFF);
const _blueText = Color(0xFF0062CC);
const _grey = Color(0xFF5A5F7D);

/// Tour step 2: the itinerary as a timeline (drag to reorder, Best order), payment,
/// the package price and Book. After Book it stays here, "Finding a tour driver…",
/// until a driver accepts (then [onBooked] opens the trip), none is available
/// (Try again / Change spots) or the customer cancels.
class TourItineraryView extends StatelessWidget {
  const TourItineraryView(
      {super.key, required this.spots, this.onBooked, this.viewModel});

  /// The picked spots, in the order they were picked.
  final List<TourSpot> spots;

  /// Opens the trip once a driver accepts. Default: back to the first page.
  final VoidCallback? onBooked;

  /// For tests; the app lets the view make its own.
  final TourItineraryViewModel? viewModel;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<TourItineraryViewModel>.reactive(
      viewModelBuilder: () => viewModel ?? TourItineraryViewModel(spots: spots),
      disposeViewModel: viewModel == null,
      onViewModelReady: (vm) => vm.init(),
      builder: (context, vm, _) {
        vm.onDriverFound ??= () => _driverFound(context);
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            foregroundColor: _navy,
            elevation: 0,
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your tour',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                Text(
                  [
                    '${vm.order.length} ${vm.order.length == 1 ? 'stop' : 'stops'}',
                    if (vm.route != null)
                      '${_hours(vm.route!.packageHours)}-hour package',
                  ].join(' · '),
                  style: const TextStyle(
                      color: _grey, fontSize: 13, fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
          body: SafeArea(child: _body(context, vm)),
          bottomNavigationBar: _bottomBar(context, vm),
        );
      },
    );
  }

  Widget? _bottomBar(BuildContext context, TourItineraryViewModel vm) {
    if (vm.route == null) return null;
    switch (vm.bookingState) {
      case TourBookingState.searching || TourBookingState.driverFound:
        return TourSearchingBar(
          startedAt: vm.searchStartedAt ?? DateTime.now(),
          found: vm.bookingState == TourBookingState.driverFound,
          cancelling: vm.cancelling,
          onCancel: () => _cancel(context, vm),
        );
      case TourBookingState.noDriver:
        return _NoDriverBar(
          booking: vm.booking,
          paidWithLoad: vm.paymentId == tourLoadPaymentId,
          onTryAgain: () => _book(context, vm),
          onChangeSpots: () {
            vm.backToEditing();
            Navigator.of(context).maybePop();
          },
        );
      case TourBookingState.editing:
        return _BookBar(vm: vm, onBook: () => _confirmAndBook(context, vm));
    }
  }

  static String _hours(double hours) => hours == hours.roundToDouble()
      ? hours.toStringAsFixed(0)
      : hours.toString();

  Widget _body(BuildContext context, TourItineraryViewModel vm) {
    if (vm.isBusy) {
      return const Center(
          child: BrandedCircularLoader(loaderSize: 80, ringSize: 100));
    }
    if (vm.route == null && vm.loadError != null) {
      return _Retry(
          message: vm.loadError!,
          onRetry: vm.pickup == null ? vm.init : vm.loadRoute);
    }
    if (vm.route == null) {
      return const Center(
          child: BrandedCircularLoader(loaderSize: 80, ringSize: 100));
    }

    final route = vm.route!;
    final current = vm.routeIsCurrent;
    final stops = {for (final stop in route.stops) stop.spotId: stop};
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        // After a reorder the totals belong to the old order: keep them, faded, until the route reloads.
        Opacity(
          opacity: current ? 1 : 0.4,
          child: TourTimeSummary(
            travelMinutes: route.totalTravelMinutes,
            timeLeftMinutes: route.timeLeftMinutes,
            packageMinutes: route.packageMinutes,
          ),
        ),
        if (current && route.exceedsPackage) ...[
          const SizedBox(height: 10),
          TourWarningNote(
              blocking: true,
              message:
                  route.warnings.firstWhere((w) => w.exceedsPackage).message),
        ],
        const SizedBox(height: 16),
        TourStopRow(
          marker: 'P',
          label: 'Pickup · now, ${DateFormat('h:mm a').format(DateTime.now())}',
          title: vm.pickup?.addressLine ?? 'Your location',
        ),
        IgnorePointer(
          ignoring: vm.isWaitingForDriver,
          child: ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorder: vm.reorder,
            proxyDecorator: (child, _, __) =>
                Material(color: Colors.transparent, elevation: 4, child: child),
            children: [
              for (var i = 0; i < vm.order.length; i++)
                _StopItem(
                  key: ValueKey(vm.order[i]),
                  index: i,
                  name: vm.names[vm.order[i]] ?? stops[vm.order[i]]?.name ?? '',
                  photoUrl: vm.covers[vm.order[i]],
                  // After a reorder the legs belong to the old order: hide them until the route reloads.
                  stop: current ? stops[vm.order[i]] : null,
                  warning: current ? route.warningFor(vm.order[i]) : null,
                ),
            ],
          ),
        ),
        // Where the tour ends: back at the pickup unless the customer picks another place.
        _DropoffItem(
          place: vm.dropoff?.addressLine,
          // After a reorder the last leg belongs to the old order: hide it until the route reloads.
          leg: current ? route.dropoff : null,
          warning: current ? route.dropoffWarning : null,
          onChange: vm.isWaitingForDriver ? null : () => _pickDropoff(context, vm),
          onUsePickup: vm.isWaitingForDriver || vm.dropoff == null ? null : () => vm.setDropoff(null),
        ),
        SizedBox(
          height: 3,
          child: vm.loadingRoute && !vm.findingBestOrder
              ? const LinearProgressIndicator(minHeight: 3)
              : null,
        ),
        if (vm.loadError != null) ...[
          const SizedBox(height: 8),
          TourWarningNote(message: vm.loadError!, blocking: true),
        ],
        if (vm.order.length > 1 && !vm.isWaitingForDriver) ...[
          const SizedBox(height: 14),
          Shimmer(
            active: vm.findingBestOrder,
            child: IgnorePointer(
              ignoring: vm.findingBestOrder,
              child: OutlinedButton.icon(
                onPressed: () => _bestOrder(context, vm),
                icon: const Icon(Icons.trending_up_rounded, size: 18),
                label: Text(vm.findingBestOrder
                    ? 'Finding the best order…'
                    : 'Best order'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _blueText,
                  minimumSize: const Size.fromHeight(44),
                  side: const BorderSide(color: _blue, width: 1.5),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Drag ☰ to change the order. Stay as long as you like at each spot.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _grey, fontSize: 12),
          ),
        ],
      ],
    );
  }

  /// The Tricycle drop-off search, reused. It saves the place in the shared [dropoffAddress],
  /// so the Tricycle screen's own drop-off is put back afterwards.
  static Future<void> _pickDropoff(BuildContext context, TourItineraryViewModel vm) async {
    final tricycleDropoff = dropoffAddress;
    dropoffAddress = vm.dropoff;
    final picked = await Navigator.push<bool>(
      context,
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, a, b) => const MapView(isPickup: false),
      ),
    );
    final place = dropoffAddress;
    dropoffAddress = tricycleDropoff;
    if (picked == true && place != null) await vm.setDropoff(place);
  }

  static Future<void> _bestOrder(
      BuildContext context, TourItineraryViewModel vm) async {
    final saved = await vm.useBestOrder();
    if (!context.mounted || saved == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(saved > 0
            ? 'Saved ${tourDuration(saved)} of travel.'
            : 'This is already the quickest order.'),
      ));
  }

  /// Book with the drop-off still at the pickup asks first: it's the default, so the customer
  /// may not have noticed it. Closing the question books nothing.
  static Future<void> _confirmAndBook(
      BuildContext context, TourItineraryViewModel vm) async {
    if (vm.dropoff == null) {
      bool? samePlace;
      void answer(bool same) {
        samePlace = same;
        Get.back();
      }

      final pickup = (vm.pickup?.addressLine ?? '').trim();
      await AlertService().showAppAlert(
        title: 'Same as your pickup?',
        content: 'Your tour will end where it starts'
            '${pickup.isEmpty ? '' : ': $pickup'}. Is that where you want to be dropped off?',
        hideCancel: false,
        cancelText: 'Change',
        cancelAction: () => answer(false),
        confirmText: 'Yes, book',
        confirmAction: () => answer(true),
      );
      if (!context.mounted || samePlace == null) return;
      if (samePlace == false) return _pickDropoff(context, vm);
    }
    await _book(context, vm);
  }

  /// Book (or Try again). The screen then shows "Finding a tour driver…" and waits.
  static Future<void> _book(
      BuildContext context, TourItineraryViewModel vm) async {
    try {
      await vm.book();
    } catch (e) {
      if (context.mounted) showError(e.toString(), context: context);
    }
  }

  static Future<void> _cancel(
      BuildContext context, TourItineraryViewModel vm) async {
    try {
      await vm.cancelSearch();
      if (context.mounted) showSuccess('Booking cancelled.', context: context);
    } catch (e) {
      if (context.mounted) showError(e.toString(), context: context);
    }
  }

  /// A driver accepted: show it for a moment, then one switch to the trip.
  void _driverFound(BuildContext context) {
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!context.mounted) return;
      if (onBooked != null) {
        onBooked!();
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
  }
}

/// No tour driver was free: book the same tour again, or go back and change the spots.
class _NoDriverBar extends StatelessWidget {
  const _NoDriverBar(
      {required this.booking,
      required this.paidWithLoad,
      required this.onTryAgain,
      required this.onChangeSpots});

  final bool booking;

  /// TODA Load was taken at booking and is given back when no driver is found.
  final bool paidWithLoad;
  final VoidCallback onTryAgain;
  final VoidCallback onChangeSpots;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE3E7F0))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TourWarningNote(
              message:
                  'No tour driver is available right now. Try again in a few minutes.'
                  '${paidWithLoad ? ' Your TODA Load has been returned.' : ''}',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onChangeSpots,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _navy,
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: Color(0xFFDCE2EE)),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('Change spots'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Opacity(
                    opacity: booking ? 0.45 : 1,
                    child: IgnorePointer(
                      ignoring: booking,
                      child: ActionButton(
                        height: 48,
                        borderRadius: 1000,
                        text: booking ? 'Booking…' : 'Try again',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                        onTap: onTryAgain,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The end of the tour: the ride from the last spot, then the drop-off card with Change
/// (and "Use pickup" once another place is chosen).
class _DropoffItem extends StatelessWidget {
  const _DropoffItem({this.place, this.leg, this.warning, this.onChange, this.onUsePickup});

  /// Null: back at the pickup.
  final String? place;
  final TourRouteDropoff? leg;
  final TourWarning? warning;
  final VoidCallback? onChange;
  final VoidCallback? onUsePickup;

  @override
  Widget build(BuildContext context) {
    final leg = this.leg;
    final detail = leg == null
        ? null
        : [
            if (leg.earliestArrival != null) 'Arrive ~${DateFormat('h:mm a').format(leg.earliestArrival!)}',
            '${tourDuration(leg.legMinutes)} from the last spot',
          ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TourLegRow(minutes: leg?.legMinutes, km: leg?.legKm),
        TourDropoffCard(
          place: place ?? 'Same as your pickup',
          detail: detail,
          onChange: onChange,
          onUsePickup: onUsePickup,
          footer: warning == null ? null : TourWarningNote(message: warning!.message, blocking: true),
        ),
      ],
    );
  }
}

/// One stop: the leg line above it, then its card. Dragged as one piece.
class _StopItem extends StatelessWidget {
  const _StopItem({
    super.key,
    required this.index,
    required this.name,
    this.photoUrl,
    this.stop,
    this.warning,
  });

  final int index;
  final String name;
  final String? photoUrl;
  final TourRouteStop? stop;
  final TourWarning? warning;

  String? get _detail {
    final stop = this.stop;
    if (stop == null) return null;
    final arrival = stop.earliestArrival == null
        ? null
        : 'Arrive ~${DateFormat('h:mm a').format(stop.earliestArrival!)}';
    final hours = stop.hours.closed
        ? 'Closed that day'
        : (stop.hours.allDay ? 'Open 24 hours' : 'Open ${stop.hours.label}');
    return [if (arrival != null) arrival, hours].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TourLegRow(minutes: stop?.legMinutes, km: stop?.legKm),
        TourStopCard(
          number: index + 1,
          name: name,
          photoUrl: photoUrl,
          detail: _detail,
          trailing: ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: 'Move $name',
              button: true,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.drag_handle_rounded, color: _grey),
              ),
            ),
          ),
          footer: warning == null
              ? null
              : TourWarningNote(message: warning!.message),
        ),
      ],
    );
  }
}

class _PaymentChoice extends StatelessWidget {
  const _PaymentChoice(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFEAF1FE) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: selected ? _blue : const Color(0xFFDCE2EE),
                  width: selected ? 1.5 : 1),
            ),
            child: Text(
              label,
              style: TextStyle(
                  color: selected ? _blueText : _navy,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
        ),
      ),
    );
  }
}

/// Payment, the package price and Book. Book waits for a current route that fits the package.
class _BookBar extends StatelessWidget {
  const _BookBar({required this.vm, required this.onBook});

  final TourItineraryViewModel vm;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final route = vm.route!;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE3E7F0))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Partners see only the one PPC TODA set for them.
                if (vm.partnerPaymentId != tourLoadPaymentId)
                  _PaymentChoice(
                    label: 'Cash',
                    selected: vm.paymentId == tourCashPaymentId,
                    onTap: () => vm.setPayment(tourCashPaymentId),
                  ),
                if (vm.partnerPaymentId == null) const SizedBox(width: 8),
                if (vm.partnerPaymentId != tourCashPaymentId)
                  _PaymentChoice(
                    label: 'TODA Load',
                    selected: vm.paymentId == tourLoadPaymentId,
                    onTap: () => vm.setPayment(tourLoadPaymentId),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '₱${NumberFormat('#,##0.##').format(route.price)}',
                        style: const TextStyle(
                            color: _navy,
                            fontSize: 22,
                            fontWeight: FontWeight.w900),
                      ),
                      const Text('Pickup included',
                          style: TextStyle(color: _grey, fontSize: 12)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: Opacity(
                    opacity: vm.canBook ? 1 : 0.45,
                    child: IgnorePointer(
                      ignoring: !vm.canBook,
                      child: ActionButton(
                        height: 52,
                        borderRadius: 1000,
                        text: vm.booking ? 'Booking…' : 'Book tour',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                        onTap: onBook,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_off_outlined,
                size: 48, color: _navy.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _navy)),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: ActionButton(
                  height: 40,
                  borderRadius: 1000,
                  text: 'Try again',
                  onTap: onRetry),
            ),
          ],
        ),
      ),
    );
  }
}
