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
  /// From this width the menu is a sidebar and there is no top bar.
  static const sidebarBreakpoint = 900.0;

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

  /// Page title shown in the top bar on phones / tablets (the page's own big
  /// heading is hidden there, so the title isn't shown twice).
  static String titleFor(String path) {
    final seg = path.split('/').where((e) => e.isNotEmpty).toList(); // ['admin', 'orders', 'abc']
    if (seg.length >= 3 && seg[1] == 'orders') {
      final id = seg[2];
      return 'Order #${id.substring(0, id.length < 8 ? id.length : 8).toUpperCase()}';
    }
    if (path == '/admin/products/new') return 'Add product';
    if (path.startsWith('/admin/products/') && path.endsWith('/edit')) return 'Edit product';
    for (final item in _items) {
      if (item.path != '/admin' && path.startsWith(item.path)) return item.label;
    }
    return 'Dashboard';
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.currentPath;
    final wide = MediaQuery.sizeOf(context).width >= AdminShell.sidebarBreakpoint;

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
            surfaceTintColor: Colors.transparent,
            foregroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.white),
            // same rounded bottom as the shop header
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
            clipBehavior: Clip.antiAlias,
            flexibleSpace: Container(
              decoration: const BoxDecoration(
                gradient: AppGradients.brand,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
            ),
            automaticallyImplyLeading: false,
            // dashboard: menu button on the left; other pages: back arrow on the left, menu on the right
            leading: path == '/admin'
                ? Builder(
                    builder: (c) => IconButton(
                      tooltip: 'Menu',
                      icon: const Icon(Icons.menu_rounded, color: Colors.white),
                      onPressed: () => Scaffold.of(c).openDrawer(),
                    ),
                  )
                : AdminBackButton(path: path, onBar: true),
            titleSpacing: 0,
            title: Text(
              path == '/admin' ? '${AppInfo.name} Admin' : titleFor(path),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: MediaQuery.sizeOf(context).width < 380 ? 16 : 18,
              ),
            ),
            actions: [
              if (newOrders > 0)
                IconButton(
                  tooltip: 'New orders',
                  onPressed: () => context.go('/admin/orders'),
                  icon: Badge.count(count: newOrders, child: const Icon(Icons.notifications_outlined, color: Colors.white)),
                ),
              if (path != '/admin')
                Builder(
                  builder: (c) => IconButton(
                    tooltip: 'Menu',
                    icon: const Icon(Icons.menu_rounded, color: Colors.white),
                    onPressed: () => Scaffold.of(c).openDrawer(),
                  ),
                ),
              const SizedBox(width: 4),
            ],
          ),
          // drawer takes about 3/4 of a phone screen (max 280 px) so the page stays visible behind it
          drawer: Drawer(
            width: (MediaQuery.sizeOf(context).width * 0.75).clamp(220.0, 280.0),
            child: menu,
          ),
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(children: [
                  Icon(icon, color: selected ? AppColors.pink : Colors.white70, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
        // scrolls when the window is short (fixes "bottom overflowed" in the menu);
        // on tall screens the bottom items still sit at the bottom
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: IntrinsicHeight(
                child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
                  ),
                  child: Transform.scale(
                    scale: 1.12,
                    child: Image.asset('assets/images/pickpick.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(Icons.shopping_bag, color: AppColors.purple)),
                  ),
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
            ),
          ),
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
    final width = MediaQuery.sizeOf(context).width;
    final phone = width < 600;
    final path = GoRouterState.of(context).uri.path;

    // Phones / tablets: the top bar already shows the title and back arrow,
    // so here we only show the page's buttons (if any).
    if (width < AdminShell.sidebarBreakpoint) {
      if (actions.isEmpty) return SizedBox(height: phone ? 12 : 16);
      return Padding(
        padding: EdgeInsets.fromLTRB(phone ? 12 : 20, 10, phone ? 12 : 20, 6),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        ),
      );
    }

    final titleRow = Row(children: [
      // every admin page except the dashboard gets a back button
      if (path != '/admin') ...[
        AdminBackButton(path: path),
        const SizedBox(width: 6),
      ],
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

/// Back button for admin pages. Goes back if there is a previous page,
/// otherwise to the logical parent:
///   /admin/products/new, /admin/products/:id/edit -> /admin/products
///   /admin/orders/:id                             -> /admin/orders
///   any other admin page                          -> /admin (dashboard)
class AdminBackButton extends StatelessWidget {
  final String path;
  final bool onBar; // true = plain white arrow for the gradient top bar
  const AdminBackButton({super.key, required this.path, this.onBar = false});

  static String parentOf(String path) {
    if (path.startsWith('/admin/products/')) return '/admin/products';
    if (path.startsWith('/admin/orders/')) return '/admin/orders';
    return '/admin';
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(parentOf(path));
    }
  }

  @override
  Widget build(BuildContext context) => onBar
      ? IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => _back(context),
        )
      : IconButton.filledTonal(
        tooltip: 'Back',
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surfaceTint,
          foregroundColor: AppColors.ink,
        ),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(parentOf(path));
          }
        },
      );
}
