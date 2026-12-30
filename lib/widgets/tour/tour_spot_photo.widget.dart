import 'package:flutter/material.dart';
import 'package:pwa/constants/colors.dart';
import 'package:pwa/widgets/network_image.widget.dart';

/// A spot's cover photo in a rounded square, or a landscape icon when there is none.
/// Used on the spot card and on the itinerary timeline.
class TourSpotPhoto extends StatelessWidget {
  const TourSpotPhoto({super.key, required this.url, this.size = 84, this.radius = 8});

  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: destinationIdleColor,
      child: Center(child: Icon(Icons.landscape_outlined, color: const Color(0xFF007BFF), size: size * 0.38)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: url == null
            ? placeholder
            : NetworkImageWidget(
                imageUrl: url!,
                memCacheWidth: (size * 3.5).round(),
                errorWidget: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}
