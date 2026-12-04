import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../services/auth_service.dart';
import '../../services/order_services.dart';

/// Layout for all /admin pages: sidebar on wide screens, drawer on phones.
/// Shows a live badge with the number of new (unseen) orders.
class AdminShell extends StatefulWidget {
  final Widget child;
  final String currentPath;
  const AdminShell({super.key, required this.child, required this.currentPath});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  // Created once so the badge listener isn't restarted on every page change.
  // Needs the Firestore index: orders (seenByAdmin ASC, createdAt DESC).
  final _unseenOrders = OrderService().watchUnseenOrders();

  static const _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined, '/admin'),
    _NavItem('Orders', Icons.receipt_long_outlined, '/admin/orders'),
    _NavItem('Products', Icons.inventory_2_outlined, '/admin/products'),
    _NavItem('Categories', Icons.category_outlined, '/admin/categories'),
    _NavItem('Delivery charges', Icons.local_shipping_outlined, '/admin/settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final path = widget.currentPath;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return StreamBuilder<List<ShopOrder>>(
      stream: _unseenOrders,
      builder: (context, snap) {
        final newOrders = snap.data?.length ?? 0;
        final menu = _Menu(items: _items, currentPath: path, newOrders: newOrders, closeDrawerOnTap: !wide);

        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                SizedBox(width: 240, child: menu),
                const VerticalDivider(width: 1),
                Expanded(child: widget.child),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('${AppInfo.name} Admin'),
            actions: [
              if (newOrders > 0)
                IconButton(
                  tooltip: 'New orders',
                  onPressed: () => context.go('/admin/orders'),
                  icon: Badge.count(count: newOrders, child: const Icon(Icons.notifications_outlined)),
                ),
            ],
          ),
          drawer: Drawer(child: menu),
          body: widget.child,
        );
      },
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final String path;
  const _NavItem(this.label, this.icon, this.path);
}

class _Menu extends StatelessWidget {
  final List<_NavItem> items;
  final String currentPath;
  final int newOrders;
  final bool closeDrawerOnTap;

  const _Menu({
    required this.items,
    required this.currentPath,
    required this.newOrders,
    required this.closeDrawerOnTap,
  });

  bool _selected(_NavItem item) =>
      item.path == '/admin' ? currentPath == '/admin' : currentPath.startsWith(item.path);

  void _go(BuildContext context, String path) {
    if (closeDrawerOnTap) Navigator.of(context).pop();
    context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Row(children: [
                Image.asset('assets/images/app_logo.png', height: 36,
                    errorBuilder: (_, _, _) => const Icon(Icons.shopping_bag, color: AppColors.purple)),
                const SizedBox(width: 10),
                const Text('Admin', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.purple)),
              ]),
            ),
            for (final item in items)
              ListTile(
                leading: Icon(item.icon),
                title: Text(item.label),
                selected: _selected(item),
                selectedColor: AppColors.purple,
                selectedTileColor: AppColors.purple.withValues(alpha: 0.08),
                trailing: item.path == '/admin/orders' && newOrders > 0
                    ? Badge.count(count: newOrders)
                    : null,
                onTap: () => _go(context, item.path),
              ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('View shop'),
              onTap: () => _go(context, '/'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Log out'),
              onTap: () async {
                final auth = context.read<AuthService>();
                if (closeDrawerOnTap) Navigator.of(context).pop();
                context.go('/');
                await auth.signOut();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Title row used at the top of each admin page
class AdminPageHeader extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  const AdminPageHeader({super.key, required this.title, this.actions = const []});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
    child: Row(
      children: [
        Expanded(
          child: Text(title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        ),
        ...actions,
      ],
    ),
  );
}