import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_services.dart';
import '../../widgets/order_progress.dart';
import '../../widgets/order_status_chip.dart';
import '../../widgets/shop_app_bar.dart';
import '../../widgets/ui_kit.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final _service = OrderService();
  Stream<List<ShopOrder>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.read<AuthProvider>().user?.uid;
    if (_stream == null && uid != null) _stream = _service.myOrders(uid);
  }

  Future<void> _cancel(ShopOrder o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: Text('Order #${o.id.substring(0, 8).toUpperCase()} will be cancelled.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep order')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel order')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.cancelMyOrder(o.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This order can no longer be cancelled. Please call the shop.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ShopAppBar(title: 'My orders'),
      body: _stream == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<ShopOrder>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return EmptyState(icon: Icons.error_outline_rounded, title: 'Could not load orders', message: '${snap.error}');
                }
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final orders = snap.data!;
                if (orders.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No orders yet',
                    message: 'Your orders will show up here.',
                    actionLabel: 'Start shopping',
                    onAction: () => context.go('/'),
                  );
                }
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: orders.length,
                      itemBuilder: (context, i) {
                        final o = orders[i];
                        return FadeSlideIn(
                          delay: FadeSlideIn.stagger(i),
                          child: SoftCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text('Order #${o.id.substring(0, 8).toUpperCase()}',
                                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                                      Text(shortDate(o.createdAt),
                                          style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                                    ]),
                                  ),
                                  OrderStatusChip(o.status),
                                ]),
                                const SizedBox(height: 16),
                                OrderProgress(status: o.status),
                                const SizedBox(height: 14),
                                for (final item in o.items)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text('• ${item.name} (${item.size}/${item.color}) × ${item.qty}'),
                                  ),
                                const Divider(height: 22),
                                Row(children: [
                                  const Text('Total (COD)  ', style: TextStyle(color: AppColors.muted)),
                                  GradientText(taka(o.total),
                                      gradient: AppGradients.pink,
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                                  const Spacer(),
                                  if (o.status == OrderStatus.pending)
                                    TextButton.icon(
                                      onPressed: () => _cancel(o),
                                      icon: const Icon(Icons.close_rounded, size: 18),
                                      label: const Text('Cancel'),
                                    ),
                                ]),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}
