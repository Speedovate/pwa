import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:pwa/models/tour_route.model.dart';
import 'package:pwa/models/tour_trip.model.dart';
import 'package:pwa/widgets/tour/tour_trip_header.widget.dart';
import 'package:pwa/widgets/tour/tour_trip_row.widget.dart';

/// How tall the tour timeline is. Dragging it up opens every stop (the map gets
/// smaller), dragging it down leaves the current stop. The trip screen's status bar
/// and the panel's own handle drag the same controller; the panel sets the limits.
class TourSheetController extends ChangeNotifier {
  static const collapsed = 96.0;

  double? _height;
  bool _animate = false;
  double _min = collapsed;
  double _max = 300;
  double _default = 300;

  /// The list's current height (before the first drag: the panel's default).
  double get height => (_height ?? _default).clamp(_min, math.max(_min, _max)).toDouble();

  /// True while settling after a fling or tap, so the change is animated.
  bool get animate => _animate;
  bool get isOpen => height >= _max - 1;

  void _setLimits({required double min, required double max, required double fallback}) {
    _min = min;
    _max = max;
    _default = fallback;
  }

  void dragBy(double dy) {
    _animate = false;
    _height = (height - dy).clamp(_min, math.max(_min, _max)).toDouble();
    notifyListeners();
  }

  /// A fling opens or closes it; a slow release stays where it is.
  void settle(double velocity) {
    if (velocity < -300) {
      _moveTo(_max);
    } else if (velocity > 300) {
      _moveTo(_min);
    }
  }

  void toggle() => _moveTo(isOpen ? _min : _max);

  void _moveTo(double value) {
    _animate = true;
    _height = value;
    notifyListeners();
  }
}

/// The customer's tour during the trip (design B, full timeline): time left, then
/// pickup → stops → drop-off as the driver marks them. Read-only: only the driver
/// marks stops. [started] is true once the customer is picked up ("enroute").
/// Drag the handle (or the status bar, through [controller]) to see more or fewer stops.
class TourTripPanel extends StatefulWidget {
  const TourTripPanel({
    super.key,
    required this.trip,
    required this.started,
    this.pickupAddress,
    this.dropoffAddress,
    this.controller,
  });

  final TourTrip trip;
  final bool started;
  final String? pickupAddress;
  final String? dropoffAddress;

  /// Shared with the status bar; the panel makes its own when none is given.
  final TourSheetController? controller;

  @override
  State<TourTripPanel> createState() => _TourTripPanelState();
}

class _TourTripPanelState extends State<TourTripPanel> {
  final _scroll = ScrollController();
  final _currentKey = GlobalKey();
  TourSheetController? _ownController;

  TourSheetController get _sheet => widget.controller ?? (_ownController ??= TourSheetController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measure();
      _revealCurrent(animate: false);
    });
  }

  /// Limits from the screen and the list: never taller than its stops, up to 62% of the screen.
  void _measure() {
    if (!mounted || !_scroll.hasClients) return;
    final screen = MediaQuery.sizeOf(context).height;
    final content = _scroll.position.maxScrollExtent + _scroll.position.viewportDimension;
    final max = math.min(screen * 0.62, content);
    final before = _sheet.height;
    _sheet._setLimits(
      min: math.min(TourSheetController.collapsed, content),
      max: max,
      fallback: math.min(300.0, screen * 0.34),
    );
    if ((before - _sheet.height).abs() > 0.5) setState(() {});
  }

  @override
  void didUpdateWidget(TourTripPanel old) {
    super.didUpdateWidget(old);
    if (old.trip.currentStop?.id != widget.trip.currentStop?.id ||
        old.trip.stops.length != widget.trip.stops.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _measure();
        _revealCurrent();
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _ownController?.dispose();
    super.dispose();
  }

  /// Scrolls only this list (not the screen around it) so the current stop is in view.
  void _revealCurrent({bool animate = true}) {
    final box = _currentKey.currentContext?.findRenderObject();
    if (!mounted || box == null || !_scroll.hasClients) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    // Closed: the current stop at the top, so its whole card fits. Otherwise a little of the row before it shows.
    final alignment = _sheet.isOpen || _sheet.height > TourSheetController.collapsed + 1 ? 0.1 : 0.0;
    final target =
        viewport.getOffsetToReveal(box, alignment).offset.clamp(0.0, _scroll.position.maxScrollExtent).toDouble();
    if (animate) {
      _scroll.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _scroll.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final started = widget.started;
    final current = trip.currentStop;
    final hours = trip.packageHours == trip.packageHours.roundToDouble()
        ? trip.packageHours.round().toString()
        : trip.packageHours.toString();
    final sheet = _sheet;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Handle + header: drag up for every stop (the map gets smaller), down for fewer; tap to switch.
        Semantics(
          button: true,
          label: 'Show more or fewer stops',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: sheet.toggle,
            onVerticalDragUpdate: (details) => sheet.dragBy(details.delta.dy),
            onVerticalDragEnd: (details) => sheet.settle(details.primaryVelocity ?? 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(color: const Color(0xFFDCE2EE), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                TourTripHeader(trip: trip),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
        // Only the list's height listens to the drag, so nothing else rebuilds.
        AnimatedBuilder(
          animation: sheet,
          builder: (context, child) => AnimatedContainer(
            duration: sheet.animate ? const Duration(milliseconds: 220) : Duration.zero,
            curve: Curves.easeOut,
            constraints: BoxConstraints(maxHeight: sheet.height),
            // After the list has its new height (next frame), bring the current stop back into view.
            onEnd: () {
              if (sheet.animate) WidgetsBinding.instance.addPostFrameCallback((_) => _revealCurrent());
            },
            child: child,
          ),
          child: SingleChildScrollView(
            controller: _scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TourTripRow(
                  marker: started ? TourTripMarker.pickupDone : TourTripMarker.pickupNext,
                  line: started ? TourTripLine.solid : TourTripLine.dashed,
                  child: TourTripText(
                    title: _place('Pickup', widget.pickupAddress),
                    subtitle: started
                        ? (trip.startedAt == null
                            ? 'Your $hours hours started'
                            : '${_time(trip.startedAt!)} · your $hours hours started')
                        : 'Your $hours hours start when the driver picks you up.',
                  ),
                ),
                for (final stop in trip.stops)
                  if (stop.isDone)
                    TourTripRow(
                      marker: TourTripMarker.done,
                      child: TourTripText(
                        title: '${stop.sequence} · ${stop.name}',
                        subtitle: _doneText(stop),
                        muted: true,
                      ),
                    )
                  else if (started && identical(stop, current))
                    TourTripRow(
                      key: _currentKey,
                      marker: TourTripMarker.current,
                      number: stop.sequence,
                      line: TourTripLine.dashed,
                      child: _CurrentStop(stop: stop),
                    )
                  else
                    TourTripRow(
                      marker: TourTripMarker.upcoming,
                      number: stop.sequence,
                      line: TourTripLine.dashed,
                      child: TourTripText(
                        title: stop.name,
                        subtitle: '${tourDuration(stop.legMinutes)} · ${stop.legKm.toStringAsFixed(1)} km',
                      ),
                    ),
                TourTripRow(
                  marker: TourTripMarker.dropoff,
                  line: TourTripLine.none,
                  child: started && current == null
                      ? TourTripText(
                          title: _place('Drop-off', widget.dropoffAddress),
                          subtitle: trip.dropoffLegMinutes == null
                              ? 'All stops done. On the way to drop-off.'
                              : 'All stops done. On the way · about ${tourDuration(trip.dropoffLegMinutes!)}',
                          subtitleColor: TourTripHeader.green,
                        )
                      : TourTripText(
                          title: _place('Drop-off', widget.dropoffAddress),
                          subtitle: trip.dropoffLegMinutes == null
                              ? 'After the last stop'
                              : 'After the last stop · ${tourDuration(trip.dropoffLegMinutes!)} · ${(trip.dropoffLegKm ?? 0).toStringAsFixed(1)} km',
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _place(String label, String? address) =>
      address == null || address.trim().isEmpty ? label : '$label · ${address.trim()}';

  /// "Done · 9:24 – 10:20 AM" when the driver's times are known, else "Done".
  String _doneText(TourTripStop stop) {
    if (stop.arrivedAt == null || stop.leftAt == null) return 'Done';
    return 'Done · ${_time(stop.arrivedAt!)} – ${_time(stop.leftAt!)}';
  }
}

String _time(DateTime value) => DateFormat.jm().format(value);

/// The stop the customer is at or heading to, highlighted in the timeline.
class _CurrentStop extends StatelessWidget {
  const _CurrentStop({required this.stop});

  final TourTripStop stop;

  @override
  Widget build(BuildContext context) {
    final status = stop.isArrived
        ? (stop.arrivedAt == null
            ? "You're here. Your driver waits until you're ready to go."
            : "You're here since ${_time(stop.arrivedAt!)}. Your driver waits until you're ready to go.")
        : 'On the way · about ${tourDuration(stop.legMinutes)} · ${stop.legKm.toStringAsFixed(1)} km';
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: const Color(0xFFF2F5FB), borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stop.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: TourTripRow.navy, fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(status, style: const TextStyle(color: Color(0xFF5A5F7D), fontSize: 13)),
        ],
      ),
    );
  }
}
