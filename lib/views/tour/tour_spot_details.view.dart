import 'package:flutter/material.dart';
import 'package:pwa/constants/colors.dart';
import 'package:pwa/models/tour_spot.model.dart';
import 'package:pwa/requests/tour.request.dart';
import 'package:pwa/utils/functions.dart';
import 'package:pwa/widgets/button.widget.dart';
import 'package:pwa/widgets/network_image.widget.dart';
import 'package:pwa/widgets/page_indicator.widget.dart';
import 'package:pwa/widgets/tour/opening_hours_badge.widget.dart';

const _navy = Color(0xFF030744);
const _blue = Color(0xFF007BFF);

/// Tour spot details: gallery, description, hours, and Add to / Remove from tour.
/// Shows what the list already has at once, then fills in the rest from GET /tours/{id}.
class TourSpotDetailsView extends StatefulWidget {
  const TourSpotDetailsView({
    super.key,
    required this.spot,
    required this.request,
    required this.selected,
    required this.onToggle,
  });

  final TourSpot spot;
  final TourRequest request;
  final ValueNotifier<List<int>> selected;

  /// Returns a message when the spot can't be added.
  final String? Function(TourSpot spot) onToggle;

  @override
  State<TourSpotDetailsView> createState() => _TourSpotDetailsViewState();
}

class _TourSpotDetailsViewState extends State<TourSpotDetailsView> {
  late TourSpot _spot = widget.spot;
  final ValueNotifier<int> _page = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    widget.request.spot(widget.spot.id).then((spot) {
      if (mounted) setState(() => _spot = spot);
    }).catchError((Object error) {
      if (mounted) showError(error, context: context);
    });
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spot = _spot;
    final images = spot.images;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _navy,
        elevation: 0,
        title: Text(spot.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: images.isEmpty
                  ? const ColoredBox(
                      color: destinationIdleColor,
                      child: Icon(Icons.landscape_outlined, color: _blue, size: 56),
                    )
                  : PageView(
                      onPageChanged: (index) => _page.value = index,
                      children: [
                        for (final url in images)
                          NetworkImageWidget(
                            imageUrl: url,
                            memCacheWidth: 900,
                            errorWidget: (_, __, ___) => const ColoredBox(color: destinationIdleColor),
                          ),
                      ],
                    ),
            ),
            if (images.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ValueListenableBuilder<int>(
                  valueListenable: _page,
                  builder: (_, page, __) => PageIndicatorWidget(
                    count: images.length,
                    currentIndex: page,
                    activeColor: _blue,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(spot.name, style: const TextStyle(color: _navy, fontSize: 20, fontWeight: FontWeight.w700)),
                  if ((spot.address ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.place_outlined, size: 16, color: _navy.withValues(alpha: 0.6)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(spot.address!, style: TextStyle(color: _navy.withValues(alpha: 0.7), fontSize: 13)),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  OpeningHoursBadge(hours: spot.today, openNow: spot.openNow),
                  const SizedBox(height: 14),
                  Text(
                    spot.description.isNotEmpty ? spot.description : spot.shortDescription,
                    style: const TextStyle(color: _navy, fontSize: 14, height: 1.45),
                  ),
                  if (spot.weeklyHours.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const _Heading('Opening hours'),
                    for (final day in spot.weeklyHours) _HoursRow(label: day.day, hours: day.hours),
                  ],
                  if (spot.specialDates.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const _Heading('Special dates'),
                    for (final date in spot.specialDates) _HoursRow(label: date.day, hours: date.hours),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ValueListenableBuilder<List<int>>(
            valueListenable: widget.selected,
            builder: (context, selected, _) {
              if (spot.closedToday && !selected.contains(spot.id)) {
                return ActionButton(
                  height: 48,
                  borderRadius: 1000,
                  mainColor: Colors.grey.shade400,
                  text: 'Closed today',
                  onTap: () {},
                );
              }
              final picked = selected.contains(spot.id);
              return ActionButton(
                height: 48,
                borderRadius: 1000,
                mainColor: picked ? Colors.white : _blue,
                borderColor: picked ? _blue : null,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: picked ? _blue : Colors.white,
                ),
                text: picked ? 'Remove from tour' : 'Add to tour',
                onTap: () {
                  final message = widget.onToggle(spot);
                  if (message != null) showError(message, context: context);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w700)),
      );
}

class _HoursRow extends StatelessWidget {
  const _HoursRow({required this.label, required this.hours});

  final String label;
  final TourHours hours;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(width: 110, child: Text(label, style: const TextStyle(color: _navy, fontSize: 13))),
            Expanded(
              child: Text(
                hours.closed ? 'Closed' : hours.label,
                style: TextStyle(
                  color: hours.closed ? Colors.grey.shade600 : _navy,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}
