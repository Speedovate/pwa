import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pwa/widgets/shimmer.widget.dart';

/// Bottom bar after Book: "Finding a tour driver…" with a shimmer, time searching
/// and Cancel; "Driver found" once one accepts. Only the clock rebuilds each second.
class TourSearchingBar extends StatefulWidget {
  const TourSearchingBar({
    super.key,
    required this.startedAt,
    required this.onCancel,
    this.cancelling = false,
    this.found = false,
  });

  final DateTime startedAt;
  final VoidCallback onCancel;
  final bool cancelling;
  final bool found;

  @override
  State<TourSearchingBar> createState() => _TourSearchingBarState();
}

class _TourSearchingBarState extends State<TourSearchingBar> {
  Timer? _clock;

  static const _navy = Color(0xFF030744);
  static const _grey = Color(0xFF5A5F7D);
  static const _green = Color(0xFF0B6B37);

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !widget.found) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  String get _elapsed {
    final seconds = DateTime.now().difference(widget.startedAt).inSeconds.clamp(0, 359999);
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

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
            Shimmer(
              active: !widget.found,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: widget.found ? const Color(0xFFE3F5EA) : const Color(0xFFEAF1FE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.found ? Icons.check_circle_rounded : Icons.person_search_rounded,
                      color: widget.found ? _green : const Color(0xFF0062CC),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.found ? 'Driver found!' : 'Finding a tour driver…',
                            style: TextStyle(
                              color: widget.found ? _green : _navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.found
                                ? 'Opening your trip…'
                                : 'Asking drivers near your pickup who accept tours.',
                            style: const TextStyle(color: _grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.found)
                      Text(_elapsed, style: const TextStyle(color: _grey, fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            if (!widget.found) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: widget.cancelling ? null : widget.onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFB3261E),
                  minimumSize: const Size.fromHeight(44),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                child: Text(widget.cancelling ? 'Cancelling…' : 'Cancel booking'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
