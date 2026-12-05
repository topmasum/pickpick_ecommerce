import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/order.dart';

/// Colored label for an order status. Used by customer and admin screens.
class OrderStatusChip extends StatelessWidget {
  final OrderStatus status;
  const OrderStatusChip(this.status, {super.key});

  static String label(OrderStatus s) => switch (s) {
        OrderStatus.pending => 'Pending',
        OrderStatus.confirmed => 'Confirmed',
        OrderStatus.shipped => 'Shipped',
        OrderStatus.delivered => 'Delivered',
        OrderStatus.cancelled => 'Cancelled',
      };

  static Color color(OrderStatus s) {
    final dark = AppColors.isDark; // lighter shades so they stay readable on dark cards
    return switch (s) {
      OrderStatus.pending => dark ? Colors.orange.shade300 : Colors.orange.shade800,
      OrderStatus.confirmed => dark ? Colors.blue.shade300 : Colors.blue.shade700,
      OrderStatus.shipped => dark ? Colors.purple.shade200 : Colors.purple.shade600,
      OrderStatus.delivered => dark ? Colors.green.shade300 : Colors.green.shade700,
      OrderStatus.cancelled => dark ? Colors.grey.shade400 : Colors.grey.shade600,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label(status), style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}
