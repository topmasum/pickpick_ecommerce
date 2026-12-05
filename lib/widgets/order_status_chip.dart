import 'package:flutter/material.dart';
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

  static Color color(OrderStatus s) => switch (s) {
    OrderStatus.pending => Colors.orange.shade800,
    OrderStatus.confirmed => Colors.blue.shade700,
    OrderStatus.shipped => Colors.purple.shade600,
    OrderStatus.delivered => Colors.green.shade700,
    OrderStatus.cancelled => Colors.grey.shade600,
  };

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