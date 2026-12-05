import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../services/cloudinary_services.dart';
import '../../services/order_services.dart';
import '../../widgets/order_status_chip.dart';
import 'admin_shell.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  final String orderId;
  const AdminOrderDetailScreen({super.key, required this.orderId});

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  final _service = OrderService();
  late final Stream<ShopOrder?> _stream = _service.watchOrder(widget.orderId);
  Future<List<String>>? _priceCheck;
  bool _markedSeen = false;
  bool _busy = false;

  /// Runs once when the order first loads
  void _onLoaded(ShopOrder o) {
    if (!_markedSeen && !o.seenByAdmin) {
      _markedSeen = true;
      _service.markSeen(o.id);
    }
    if (_priceCheck == null && o.status == OrderStatus.pending) {
      _priceCheck = _service.verifyPrices(o);
    }
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    if (!mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(success)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(cleanError(e)), backgroundColor: Colors.red.shade700));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmDialog(String title, String message, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Back')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _cancel(ShopOrder o) async {
    final restock = o.status == OrderStatus.confirmed || o.status == OrderStatus.shipped;
    final ok = await _confirmDialog(
      'Cancel order?',
      restock
          ? 'Stock for these items will be added back.'
          : 'The order will be marked as cancelled.',
      'Cancel order',
    );
    if (ok) await _run(() => _service.cancelOrderAdmin(o.id), 'Order cancelled');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<ShopOrder?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) {
            return snap.connectionState == ConnectionState.active
                ? const Center(child: Text('Order not found.'))
                : const Center(child: CircularProgressIndicator());
          }
          final o = snap.data!;
          _onLoaded(o);

          return ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              AdminPageHeader(
                title: 'Order #${o.id.substring(0, 8).toUpperCase()}',
                actions: [
                  OrderStatusChip(o.status),
                  const SizedBox(width: 8),
                  TextButton(onPressed: () => context.go('/admin/orders'), child: const Text('All orders')),
                ],
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Placed ${shortDate(o.createdAt)} · Cash on Delivery',
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 12),
                        _customerCard(o),
                        _itemsCard(o),
                        if (o.status == OrderStatus.pending) _priceCheckCard(),
                        const SizedBox(height: 8),
                        _actions(o),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _card(String title, List<Widget> children) => Card(
        color: AppColors.surface,
        margin: const EdgeInsets.only(bottom: 14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...children,
          ]),
        ),
      );

  Widget _customerCard(ShopOrder o) => _card('Customer', [
        Text(o.shipping.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        Row(children: [
          SelectableText(o.shipping.phone),
          IconButton(
            tooltip: 'Copy phone',
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: o.shipping.phone));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Phone copied')));
            },
          ),
        ]),
        SelectableText('${o.shipping.address}, ${o.shipping.city}'),
        const SizedBox(height: 6),
        Text(o.deliveryZone == 'inside_dhaka' ? 'Inside Dhaka' : 'Outside Dhaka',
            style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600)),
      ]);

  Widget _itemsCard(ShopOrder o) => _card('Items', [
        for (final i in o.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: i.image.isEmpty
                      ? const Icon(Icons.image_outlined)
                      : CachedNetworkImage(imageUrl: CloudinaryService.thumb(i.image, width: 150), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('Size ${i.size} · ${i.color} · ${taka(i.price)} × ${i.qty}',
                      style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              Text(taka(i.lineTotal)),
            ]),
          ),
        const Divider(),
        _row('Subtotal', taka(o.subtotal)),
        _row('Delivery', taka(o.deliveryCharge)),
        _row('Total to collect', taka(o.total), bold: true),
      ]);

  Widget _priceCheckCard() => FutureBuilder<List<String>>(
        future: _priceCheck,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: LinearProgressIndicator(),
            );
          }
          final problems = snap.data!;
          final ok = problems.isEmpty;
          return Card(
            color: ok ? AppColors.successBg : AppColors.warningBg,
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(ok ? Icons.verified_outlined : Icons.warning_amber_rounded,
                    color: ok
                        ? (AppColors.isDark ? Colors.green.shade300 : Colors.green.shade700)
                        : (AppColors.isDark ? Colors.orange.shade300 : Colors.orange.shade800)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ok ? 'Prices match the current catalog' : 'Check before confirming',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    for (final p in problems) Text('• $p'),
                  ]),
                ),
              ]),
            ),
          );
        },
      );

  Widget _actions(ShopOrder o) {
    final buttons = <Widget>[];
    switch (o.status) {
      case OrderStatus.pending:
        buttons.add(FilledButton.icon(
          onPressed: _busy
              ? null
              : () async {
                  final ok = await _confirmDialog('Confirm order?',
                      'Call the customer first. Confirming reduces stock for these items.', 'Confirm');
                  if (ok) await _run(() => _service.confirmOrder(o.id), 'Order confirmed, stock updated');
                },
          icon: const Icon(Icons.check),
          label: const Text('Confirm order'),
        ));
      case OrderStatus.confirmed:
        buttons.add(FilledButton.icon(
          onPressed: _busy
              ? null
              : () => _run(() => _service.setStatus(o.id, OrderStatus.shipped), 'Marked as shipped'),
          icon: const Icon(Icons.local_shipping_outlined),
          label: const Text('Mark shipped'),
        ));
      case OrderStatus.shipped:
        buttons.add(FilledButton.icon(
          onPressed: _busy
              ? null
              : () => _run(() => _service.setStatus(o.id, OrderStatus.delivered), 'Marked as delivered'),
          icon: const Icon(Icons.done_all),
          label: const Text('Mark delivered (cash received)'),
        ));
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
        break;
    }
    if (o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled) {
      buttons.add(OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700, side: BorderSide(color: Colors.red.shade300)),
        onPressed: _busy ? null : () => _cancel(o),
        icon: const Icon(Icons.close),
        label: const Text('Cancel order'),
      ));
    }
    if (buttons.isEmpty) {
      return Text('This order is ${OrderStatusChip.label(o.status).toLowerCase()}. No further actions.',
          style: Theme.of(context).textTheme.bodySmall);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in buttons) Padding(padding: const EdgeInsets.only(bottom: 10), child: b),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [Expanded(child: Text(label, style: style)), Text(value, style: style)]),
    );
  }
}
