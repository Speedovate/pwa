import 'package:flutter/material.dart';
import 'package:pwa/widgets/button.widget.dart';

/// TODA Load balance on the new home's header ("₱250 Load"). Tap opens TODA Load.
class LoadChip extends StatelessWidget {
  const LoadChip({super.key, required this.balanceText, required this.onTap});

  /// e.g. "₱250", or "₱•••" while it loads.
  final String balanceText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'TODA Load $balanceText',
      excludeSemantics: true,
      child: WidgetButton(
        borderRadius: 99,
        mainColor: Colors.white.withValues(alpha: 0.12),
        useDefaultHoverColor: false,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF7FE0A6), width: 2),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '₱',
                  style: TextStyle(color: Color(0xFF7FE0A6), fontSize: 10, height: 1, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$balanceText Load',
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
