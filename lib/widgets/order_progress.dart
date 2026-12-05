import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/order.dart';

/// Pending → Confirmed → Shipped → Delivered tracker. Cancelled shows a red bar.
class OrderProgress extends StatelessWidget {
  final OrderStatus status;
  const OrderProgress({super.key, required this.status});

  static const _steps = [
    (OrderStatus.pending, 'Placed', Icons.receipt_rounded),
    (OrderStatus.confirmed, 'Confirmed', Icons.thumb_up_alt_rounded),
    (OrderStatus.shipped, 'Shipped', Icons.local_shipping_rounded),
    (OrderStatus.delivered, 'Delivered', Icons.home_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    if (status == OrderStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(Icons.cancel_rounded, color: Colors.red.shade600, size: 20),
          const SizedBox(width: 8),
          Text('This order was cancelled', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w700)),
        ]),
      );
    }
    final current = _steps.indexWhere((s) => s.$1 == status);
    return Row(children: [
      for (var i = 0; i < _steps.length; i++) ...[
        Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: i <= current ? AppGradients.brand : null,
              color: i <= current ? null : const Color(0xFFEDE6F4),
            ),
            child: Icon(_steps[i].$3, size: 16, color: i <= current ? Colors.white : const Color(0xFFB9A9CC)),
          ),
          const SizedBox(height: 4),
          Text(_steps[i].$2,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: i <= current ? AppColors.purple : AppColors.muted,
              )),
        ]),
        if (i < _steps.length - 1)
          Expanded(
            child: Container(
              height: 3,
              margin: const EdgeInsets.only(bottom: 16, left: 2, right: 2),
              decoration: BoxDecoration(
                gradient: i < current ? AppGradients.brand : null,
                color: i < current ? null : const Color(0xFFEDE6F4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    ]);
  }
}
