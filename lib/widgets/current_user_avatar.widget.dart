import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pwa/widgets/network_image.widget.dart';
import 'package:pwa/widgets/top_cropped_network_image.widget.dart';

/// The customer's round profile photo in the side menu (moved from the map screen
/// so the new home's menu shows the same picture). Selfies taken in the app
/// ("mobile_…" files, and "php…" files from 6 June 2026) show only their top part.
class CurrentUserAvatar extends StatelessWidget {
  const CurrentUserAvatar({
    super.key,
    required this.photoUrl,
    this.createdAt,
  });

  final String photoUrl;

  /// When the account was made; decides the crop for "php…" photos.
  final DateTime? createdAt;

  static final DateTime _phpStyleProfilePhotoStartDate = DateTime(2026, 6, 6);
  static const double _topHalfVisibleFractionWeb = 0.55;
  static const double _topHalfVisibleFractionMobile = 0.60;

  String get _fileName {
    final rawUrl = photoUrl.trim();
    if (rawUrl.isEmpty) return "";
    final uri = Uri.tryParse(rawUrl);
    return uri?.pathSegments.isNotEmpty == true ? uri!.pathSegments.last : rawUrl.split("/").last;
  }

  bool get _useTopHalf {
    final isMobile = GetPlatform.isAndroid || GetPlatform.isIOS;
    if (!(isMobile || kIsWeb)) return false;
    final name = _fileName.toLowerCase();
    if (name.startsWith("mobile_")) return true;
    final created = createdAt;
    if (created == null) return false;
    final day = DateTime(created.year, created.month, created.day);
    return name.startsWith("php") && !day.isBefore(_phpStyleProfilePhotoStartDate);
  }

  @override
  Widget build(BuildContext context) {
    if (_useTopHalf) {
      final imageProvider = safeNetworkImageProvider(photoUrl, cacheWidth: 600);
      if (imageProvider == null) return const _AvatarFallback();
      final isMobile = GetPlatform.isAndroid || GetPlatform.isIOS;
      return TopCroppedNetworkImage(
        imageProvider: imageProvider,
        visibleFraction: isMobile ? _topHalfVisibleFractionMobile : _topHalfVisibleFractionWeb,
        loadingChild: const _AvatarLoading(),
        errorChild: const _AvatarFallback(),
      );
    }
    return NetworkImageWidget(
      fit: BoxFit.cover,
      memCacheWidth: 600,
      imageUrl: photoUrl,
      progressIndicatorBuilder: (_, __, ___) => const _AvatarLoading(),
      errorWidget: (_, __, ___) => const _AvatarFallback(),
    );
  }
}

class _AvatarLoading extends StatelessWidget {
  const _AvatarLoading();

  @override
  Widget build(BuildContext context) => const SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeCap: StrokeCap.round,
                strokeWidth: 2,
                color: Color(0xFF007BFF),
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ),
      );
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) => const SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(color: Color(0xFF030744), shape: BoxShape.circle),
          child: Center(child: Icon(Icons.person_outline_outlined, color: Colors.white)),
        ),
      );
}
