import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../services/settings_service.dart';
import '../../widgets/ui_kit.dart';
import 'admin_shell.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _pending = FirebaseFirestore.instance
      .collection(Col.orders)
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.size);
  final _products = ProductService().watchAll();
  final _delivery = SettingsService().watchDelivery();

  @override
  Widget build(BuildContext context) {
    final qaW = Screen.isPhone(context) ? double.infinity : 210.0; // quick action buttons
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          const AdminPageHeader(title: 'Dashboard'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LayoutBuilder(builder: (context, box) {
              // phone: 1 card per row, tablet: 2, desktop: fixed 250px cards
              final avail = box.maxWidth;
              final cardW = avail < 520 ? avail : (avail < 820 ? (avail - 16) / 2 : 250.0);
              return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                StreamBuilder<int>(
                  stream: _pending,
                  builder: (_, s) => FadeSlideIn(
                    child: _StatCard(
                      width: cardW,
                      label: 'Pending orders',
                      value: s.hasData ? '${s.data}' : '…',
                      icon: Icons.pending_actions_rounded,
                      gradient: AppGradients.pink,
                      onTap: () => context.go('/admin/orders'),
                    ),
                  ),
                ),
                StreamBuilder<List<Product>>(
                  stream: _products,
                  builder: (_, s) {
                    final products = s.data ?? const <Product>[];
                    final lowStock = products.where((p) => p.isActive && p.totalStock <= 3).length;
                    return Wrap(spacing: 16, runSpacing: 16, children: [
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 80),
                        child: _StatCard(
                      width: cardW,
                          label: 'Products',
                          value: s.hasData ? '${products.length}' : '…',
                          icon: Icons.inventory_2_rounded,
                          gradient: AppGradients.brand,
                          onTap: () => context.go('/admin/products'),
                        ),
                      ),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 160),
                        child: _StatCard(
                      width: cardW,
                          label: 'Low stock (≤3)',
                          value: s.hasData ? '$lowStock' : '…',
                          icon: Icons.warning_amber_rounded,
                          gradient: const LinearGradient(colors: [Color(0xFFFF8A00), Color(0xFFFFB648)]),
                          onTap: () => context.go('/admin/products'),
                        ),
                      ),
                    ]);
                  },
                ),
                StreamBuilder<DeliveryCharges?>(
                  stream: _delivery,
                  builder: (_, s) => FadeSlideIn(
                    delay: const Duration(milliseconds: 240),
                    child: _StatCard(
                      width: cardW,
                      label: 'Delivery (in / out Dhaka)',
                      value: s.data == null ? 'Not set' : '${taka(s.data!.insideDhaka)} / ${taka(s.data!.outsideDhaka)}',
                      icon: Icons.local_shipping_rounded,
                      gradient: const LinearGradient(colors: [Color(0xFF00A6A6), Color(0xFF3DD6C6)]),
                      onTap: () => context.go('/admin/settings'),
                    ),
                  ),
                ),
              ],
            );
            }),
          ),
          const SectionHeader(title: 'Quick actions', padding: EdgeInsets.fromLTRB(20, 30, 20, 12)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(spacing: 12, runSpacing: 12, children: [
              SizedBox(
                width: qaW,
                child: GradientButton(
                  label: 'Add product',
                  icon: Icons.add_rounded,
                  onPressed: () => context.go('/admin/products/new'),
                ),
              ),
              SizedBox(
                width: qaW,
                child: GradientButton(
                  label: 'Add banner',
                  icon: Icons.view_carousel_rounded,
                  gradient: AppGradients.pink,
                  onPressed: () => context.go('/admin/banners'),
                ),
              ),
              SizedBox(
                width: qaW,
                child: GradientButton(
                  label: 'Categories',
                  icon: Icons.category_rounded,
                  gradient: const LinearGradient(colors: [Color(0xFF00A6A6), Color(0xFF3DD6C6)]),
                  onPressed: () => context.go('/admin/categories'),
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
  final Gradient gradient;
  final VoidCallback onTap;
  final double width;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.gradient,
    required this.onTap,
    this.width = 250,
  });

  @override
  Widget build(BuildContext context) => HoverLift(
        child: SizedBox(
          width: width,
          child: Container(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: AppShadows.card,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: onTap,
                child: Stack(children: [
                  Positioned(
                    right: -18,
                    bottom: -18,
                    child: Icon(icon, size: 110, color: Colors.white.withValues(alpha: 0.15)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      Text(value,
                          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text(label, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}
