import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';

/// Gradient app bar used on customer pages (except home, which has its own header).
class ShopAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final bool showCart;

  const ShopAppBar({super.key, this.title, this.showCart = true});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    // same rounded bottom as the home page header
    const radius = BorderRadius.vertical(bottom: Radius.circular(28));
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      iconTheme: const IconThemeData(color: Colors.white),
      shape: const RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppGradients.brand, borderRadius: radius)),
      leading: const ShopBackButton(),
      titleSpacing: 0,
      title: Text(
        (title == null || title!.isEmpty) ? AppInfo.name : title!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          // smaller title on phones so names like "My account" fit next to the icons
          fontSize: MediaQuery.sizeOf(context).width < 380 ? 16 : (MediaQuery.sizeOf(context).width < 600 ? 17.5 : 20),
        ),
      ),
      actions: [
        if (showCart) const CartIconButton(),
        const AccountIconButton(),
        const SizedBox(width: 6),
      ],
    );
  }
}

/// Back arrow for customer pages: goes to the previous page, or to a sensible
/// parent page when the page was opened directly (e.g. from a shared link).
class ShopBackButton extends StatelessWidget {
  final Color color;
  const ShopBackButton({super.key, this.color = Colors.white});

  static String _parentOf(String path) {
    if (path.startsWith('/checkout')) return '/cart';
    if (path.startsWith('/orders')) return '/profile';
    return '/';
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Back',
        icon: Icon(Icons.arrow_back_ios_new_rounded, color: color),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(_parentOf(GoRouterState.of(context).uri.path));
          }
        },
      );
}

/// Cart icon whose badge pops (scale animation) every time the count changes.
class CartIconButton extends StatelessWidget {
  final Color color;
  const CartIconButton({super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<CartProvider>().count;
    return IconButton(
      tooltip: 'Cart',
      onPressed: () => context.push('/cart'),
      icon: Stack(clipBehavior: Clip.none, children: [
        Icon(Icons.shopping_bag_outlined, color: color, size: 26),
        if (count > 0)
          Positioned(
            right: -6,
            top: -6,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut), child: child),
              child: Container(
                key: ValueKey(count),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  gradient: AppGradients.pink,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text('$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
      ]),
    );
  }
}

class AccountIconButton extends StatelessWidget {
  final Color color;
  const AccountIconButton({super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return IconButton(
      tooltip: auth.isLoggedIn ? 'My account' : 'Log in',
      onPressed: () => context.push(auth.isLoggedIn ? '/profile' : '/login'),
      icon: Icon(auth.isLoggedIn ? Icons.account_circle_rounded : Icons.person_outline_rounded, color: color, size: 26),
    );
  }
}
