import 'package:flutter/material.dart';

/// ⚠ and the reason, for example "Ugong Rock opens at 8:27 AM…".
class TourWarningNote extends StatelessWidget {
  const TourWarningNote({super.key, required this.message, this.blocking = false});

  final String message;

  /// Red when it stops the booking; amber when it's only a heads-up.
  final bool blocking;

  @override
  Widget build(BuildContext context) {
    final color = blocking ? const Color(0xFFB3261E) : const Color(0xFF7A4A00);
    final background = blocking ? const Color(0xFFFDECEA) : const Color(0xFFFFF4E0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(blocking ? Icons.block_rounded : Icons.warning_amber_rounded, size: 15, color: color),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(message, style: TextStyle(color: color, fontSize: 12, height: 1.35))),
        ],
      ),
    );
  }
}
