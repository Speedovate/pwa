import 'package:flutter/material.dart';
import 'package:pwa/widgets/button.widget.dart';

/// "Where to go?" on the new home. Opens the Tricycle booking with the drop-off search.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key, required this.onTap, this.hint = 'Where to go?'});

  final VoidCallback onTap;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: const Color(0xFF030744).withValues(alpha: 0.16), blurRadius: 10, offset: const Offset(0, 2)),
        ],
      ),
      child: Semantics(
        button: true,
        label: hint,
        excludeSemantics: true,
        child: WidgetButton(
          borderRadius: 14,
          useDefaultHoverColor: false,
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                const SizedBox(width: 16),
                const Icon(Icons.search_rounded, color: Color(0xFF007BFF), size: 24),
                const SizedBox(width: 12),
                Text(
                  hint,
                  style: const TextStyle(color: Color(0xFF030744), fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
