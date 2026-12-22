import 'package:flutter/material.dart';
import 'package:pwa/widgets/button.widget.dart';

/// A coloured card on the new home (the Tour banner): small label, title, text, arrow.
class PromoBannerCard extends StatelessWidget {
  const PromoBannerCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.text,
    required this.background,
    required this.onTap,
  });

  final String eyebrow;
  final String title;
  final String text;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WidgetButton(
      borderRadius: 14,
      mainColor: background,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    eyebrow,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 4),
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(color: Colors.white, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 26),
          ],
        ),
      ),
    );
  }
}
