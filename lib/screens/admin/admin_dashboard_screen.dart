import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../services/settings_service.dart';
import '../../core/utils/formatters.dart';
import 'admin_shell.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pendingOrders = FirebaseFirestore.instance
        .collection(Col.orders)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((s) => s.size);

    return Scaffold(
      body: ListView(
        children: [
          const AdminPageHeader(title: 'Dashboard'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                StreamBuilder<int>(
                  stream: pendingOrders,
                  builder: (_, s) => _StatCard(
                    label: 'Pending orders',
                    value: s.hasData ? '${s.data}' : '…',
                    icon: Icons.pending_actions,
                    onTap: () => context.go('/admin/orders'),
                  ),
                ),
                StreamBuilder<List<Product>>(
                  stream: ProductService().watchAll(),
                  builder: (_, s) {
                    final products = s.data ?? const <Product>[];
                    final lowStock = products.where((p) => p.isActive && p.totalStock <= 3).length;
                    return Wrap(spacing: 16, runSpacing: 16, children: [
                      _StatCard(
                        label: 'Products',
                        value: s.hasData ? '${products.length}' : '…',
                        icon: Icons.inventory_2_outlined,
                        onTap: () => context.go('/admin/products'),
                      ),
                      _StatCard(
                        label: 'Low stock (≤3)',
                        value: s.hasData ? '$lowStock' : '…',
                        icon: Icons.warning_amber_outlined,
                        onTap: () => context.go('/admin/products'),
                      ),
                    ]);
                  },
                ),
                StreamBuilder<DeliveryCharges?>(
                  stream: SettingsService().watchDelivery(),
                  builder: (_, s) => _StatCard(
                    label: 'Delivery (in / out Dhaka)',
                    value: s.data == null
                        ? 'Not set'
                        : '${taka(s.data!.insideDhaka)} / ${taka(s.data!.outsideDhaka)}',
                    icon: Icons.local_shipping_outlined,
                    onTap: () => context.go('/admin/settings'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(spacing: 12, runSpacing: 12, children: [
              SizedBox(
                width: 200,
                child: FilledButton.icon(
                  onPressed: () => context.go('/admin/products/new'),
                  icon: const Icon(Icons.add),
                  label: const Text('Add product'),
                ),
              ),
              SizedBox(
                width: 200,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/admin/categories'),
                  icon: const Icon(Icons.category_outlined),
                  label: const Text('Categories'),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  const _StatCard({required this.label, required this.value, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    child: Card(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
        ),
      ),
    ),
  );
}