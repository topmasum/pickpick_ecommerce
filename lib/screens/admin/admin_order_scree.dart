import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../services/order_services.dart';
import '../../widgets/order_status_chip.dart';
import 'admin_shell.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final _stream = OrderService().allOrders(); // newest 200
  OrderStatus? _filter = OrderStatus.pending; // open on pending orders
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<ShopOrder>>(
        stream: _stream,
        builder: (context, snap) {
          final all = snap.data ?? const <ShopOrder>[];
          int count(OrderStatus? s) => s == null ? all.length : all.where((o) => o.status == s).length;

          final orders = all
              .where((o) => _filter == null || o.status == _filter)
              .where((o) =>
                  _search.isEmpty ||
                  o.id.toLowerCase().startsWith(_search) ||
                  o.shipping.phone.contains(_search) ||
                  o.shipping.name.toLowerCase().contains(_search))
              .toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(title: 'Orders'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search by order #, phone or name',
                  ),
                  onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                ),
              ),
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  children: [
                    _chip('All (${count(null)})', _filter == null, () => setState(() => _filter = null)),
                    for (final s in OrderStatus.values)
                      _chip('${OrderStatusChip.label(s)} (${count(s)})', _filter == s,
                          () => setState(() => _filter = s)),
                  ],
                ),
              ),
              Expanded(
                child: snap.hasError
                    ? Center(child: Text('Error: ${snap.error}'))
                    : !snap.hasData
                        ? const Center(child: CircularProgressIndicator())
                        : orders.isEmpty
                            ? const Center(child: Text('No orders here.'))
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                                itemCount: orders.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 8),
                                itemBuilder: (context, i) => _OrderTile(order: orders[i]),
                              ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: AppColors.purple,
          labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink),
          onSelected: (_) => onTap(),
        ),
      );
}

class _OrderTile extends StatelessWidget {
  final ShopOrder order;
  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final itemCount = order.items.fold<int>(0, (s, i) => s + i.qty);
    return Card(
      color: AppColors.surface,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go('/admin/orders/${order.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (!order.seenByAdmin)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: const BoxDecoration(color: AppColors.pink, shape: BoxShape.circle),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text('#${order.id.substring(0, 8).toUpperCase()}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      if (!order.seenByAdmin)
                        const Text('NEW', style: TextStyle(color: AppColors.pink, fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 4),
                    Text('${order.shipping.name} · ${order.shipping.phone}', maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      '${shortDate(order.createdAt)} · $itemCount item(s) · '
                      '${order.deliveryZone == 'inside_dhaka' ? 'Inside Dhaka' : 'Outside Dhaka'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(taka(order.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  OrderStatusChip(order.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
