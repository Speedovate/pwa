import 'package:flutter/material.dart';

class PartnerDashboardHeader extends StatelessWidget {
  const PartnerDashboardHeader({
    required this.brand,
    required this.accountName,
    required this.avatar,
    required this.paymentMode,
    required this.onOpenProfile,
    super.key,
  });

  final String? brand;
  final String? accountName;
  final Widget avatar;
  final String paymentMode;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF030744);
    final brandName = brand?.trim() ?? '';
    final name = accountName?.trim() ?? '';
    final displayName = brandName.isNotEmpty ? brandName : name;
    final paymentLabel = switch (paymentMode) {
      'cash' => 'Cash',
      'load' => 'Load',
      _ => 'Unavailable',
    };
    final isPaymentModeAvailable =
        paymentMode == 'cash' || paymentMode == 'load';
    final badgeColor = isPaymentModeAvailable ? Colors.red : Colors.blueGrey;

    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: 'Open partner profile',
            button: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onOpenProfile,
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  children: [
                    ClipOval(
                        child: SizedBox.square(dimension: 40, child: avatar)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        displayName.isEmpty ? 'Partner' : displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.15,
                          fontWeight: FontWeight.w600,
                          color: navy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                paymentLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: badgeColor,
                ),
              ),
              if (isPaymentModeAvailable) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: Colors.red,
                  semanticLabel: 'Locked payment mode',
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
