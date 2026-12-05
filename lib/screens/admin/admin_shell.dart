import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../providers/theme_provider.dart';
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
  // One listener for the whole admin session (not restarted on page changes).
  // Needs the Firestore index: orders (seenByAdmin ASC, createdAt DESC).
  StreamSubscription<List<ShopOrder>>? _sub;
  int _newOrders = 0;
  bool _firstEvent = true;

  @override
  void initState() {
    super.initState();
    _sub = OrderService().watchUnseenOrders().listen((orders) {
      if (!mounted) return;
      final increased = orders.length > _newOrders;
      setState(() => _newOrders = orders.length);
      // Alert only for orders that arrive while the admin panel is open
      if (increased && !_firstEvent) {
        final latest = orders.first;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 8),
          backgroundColor: AppColors.purple,
          content: Text('New order from ${latest.shipping.name} · ${latest.shipping.phone}'),
          action: SnackBarAction(
            label: 'Open',
            textColor: Colors.white,
            onPressed: () => context.go('/admin/orders/${latest.id}'),
          ),
        ));
      }
      _firstEvent = false;
    }, onError: (_) {}); // missing index -> no badge; see console for the index link
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  static const _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined, '/admin'),
    _NavItem('Analytics', Icons.insights_outlined, '/admin/analytics'),
    _NavItem('Orders', Icons.receipt_long_outlined, '/admin/orders'),
    _NavItem('Reviews', Icons.reviews_outlined, '/admin/reviews'),
    _NavItem('Products', Icons.inventory_2_outlined, '/admin/products'),
    _NavItem('Categories', Icons.category_outlined, '/admin/categories'),
    _NavItem('Banners', Icons.view_carousel_outlined, '/admin/banners'),
    _NavItem('Delivery charges', Icons.local_shipping_outlined, '/admin/settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final path = widget.currentPath;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final newOrders = _newOrders;
    return Builder(
      builder: (context) {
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
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppGradients.brand)),
            title: const Text('${AppInfo.name} Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            actions: [
              if (newOrders > 0)
                IconButton(
                  tooltip: 'New orders',
                  onPressed: () => context.go('/admin/orders'),
                  icon: Badge.count(count: newOrders, child: const Icon(Icons.notifications_outlined, color: Colors.white)),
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
    Widget tile({required IconData icon, required String label, required bool selected, Widget? trailing, required VoidCallback onTap}) =>
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          child: Material(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Icon(icon, color: selected ? AppColors.pink : Colors.white70, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(label,
                        style: TextStyle(
                          color: selected ? AppColors.purple : Colors.white,
                          fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                        )),
                  ),
                  ?trailing,
                ]),
              ),
            ),
          ),
        );

    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.dark),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  padding: EdgeInsets.zero,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Image.asset('assets/images/pickpick.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(Icons.shopping_bag, color: AppColors.purple)),
                ),
                const SizedBox(width: 12),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(AppInfo.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                  Text('Admin panel', style: TextStyle(fontSize: 12, color: Colors.white60)),
                ]),
              ]),
            ),
            for (final item in items)
              tile(
                icon: item.icon,
                label: item.label,
                selected: _selected(item),
                trailing: item.path == '/admin/orders' && newOrders > 0 ? Badge.count(count: newOrders) : null,
                onTap: () => _go(context, item.path),
              ),
            const Spacer(),
            const Divider(color: Colors.white24, indent: 16, endIndent: 16),
            Builder(builder: (context) {
              final theme = context.watch<ThemeProvider>();
              return tile(
                icon: ThemeProvider.icon(theme.mode),
                label: 'Theme: ${ThemeProvider.label(theme.mode)}',
                selected: false,
                onTap: theme.cycle, // System -> Light -> Dark
              );
            }),
            tile(icon: Icons.storefront_outlined, label: 'View shop', selected: false, onTap: () => _go(context, '/')),
            tile(
              icon: Icons.logout_rounded,
              label: 'Log out',
              selected: false,
              onTap: () async {
                final auth = context.read<AuthService>();
                if (closeDrawerOnTap) Navigator.of(context).pop();
                context.go('/');
                await auth.signOut();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// Title row used at the top of each admin page.
/// On phones the action buttons move under the title so nothing gets squeezed.
class AdminPageHeader extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  const AdminPageHeader({super.key, required this.title, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width < 600;
    final titleRow = Row(children: [
      Container(
        width: 6,
        height: phone ? 24 : 28,
        decoration: BoxDecoration(gradient: AppGradients.pink, borderRadius: BorderRadius.circular(4)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: phone ? 21 : 26, fontWeight: FontWeight.w900, color: AppColors.text)),
      ),
      if (!phone) ...actions,
    ]);
    return Padding(
      padding: EdgeInsets.fromLTRB(phone ? 16 : 20, phone ? 16 : 24, phone ? 16 : 20, phone ? 10 : 14),
      child: phone && actions.isNotEmpty
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              titleRow,
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: actions),
            ])
          : titleRow,
    );
  }
}
