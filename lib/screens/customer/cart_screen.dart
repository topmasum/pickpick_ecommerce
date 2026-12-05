import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/cart_item.dart';
import '../../providers/cart_provider.dart';
import '../../services/cloudinary_services.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/shop_app_bar.dart';
import '../../widgets/ui_kit.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      appBar: const ShopAppBar(title: 'My cart', showCart: false),
      bottomNavigationBar: (cart.isEmpty || wide) ? null : _CheckoutBar(subtotal: cart.subtotal),
      body: cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Find something you love and add it here.',
              actionLabel: 'Start shopping',
              onAction: () => context.go('/'),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: wide
                    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 3, child: _list(context, cart)),
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(0, 20, 20, 20),
                            child: _summary(context, cart),
                          ),
                        ),
                      ])
                    : _list(context, cart),
              ),
            ),
    );
  }

  Widget _list(BuildContext context, CartProvider cart) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('${cart.count} item(s)', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          for (var i = 0; i < cart.items.length; i++)
            FadeSlideIn(
              delay: FadeSlideIn.stagger(i),
              child: _CartTile(item: cart.items[i]),
            ),
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.swipe_left_rounded, size: 16, color: AppColors.muted),
            const SizedBox(width: 6),
            Text('Swipe an item left to remove it', style: TextStyle(color: AppColors.muted.withValues(alpha: 0.8), fontSize: 12)),
          ]),
        ],
      );

  Widget _summary(BuildContext context, CartProvider cart) => SoftCard(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const IconTitle(icon: Icons.receipt_long_rounded, title: 'Order summary'),
          Row(children: [
            const Expanded(child: Text('Subtotal')),
            Text(taka(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 6),
          Text('Delivery charge is added at checkout', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
          const SizedBox(height: 20),
          GradientButton(
            label: 'Checkout',
            icon: Icons.lock_rounded,
            onPressed: () => context.push('/checkout'),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: () => context.go('/'), child: const Text('Continue shopping')),
        ]),
      );
}

class _CartTile extends StatelessWidget {
  final CartItem item;
  const _CartTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(item.key),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        final cart = context.read<CartProvider>();
        cart.remove(item.key);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.name} removed')));
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(gradient: AppGradients.pink, borderRadius: BorderRadius.circular(AppTheme.radius)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
      ),
      child: SoftCard(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            onTap: () => context.push('/product/${item.productId}'),
            borderRadius: BorderRadius.circular(14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 92,
                height: 92,
                child: item.image.isEmpty
                    ? Container(decoration: BoxDecoration(gradient: AppGradients.soft))
                    : CachedNetworkImage(imageUrl: CloudinaryService.thumb(item.image, width: 250), fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(item.name,
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                InkWell(
                  onTap: () => context.read<CartProvider>().remove(item.key),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Wrap(spacing: 6, children: [
                _Tag(item.size),
                _Tag(item.color),
              ]),
              const SizedBox(height: 10),
              LayoutBuilder(builder: (context, c) {
                final price = GradientText(taka(item.lineTotal),
                    gradient: AppGradients.pink, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17));
                final stepper = QuantityStepper(
                  value: item.qty,
                  max: item.maxStock,
                  compact: c.maxWidth < 220,
                  onChanged: (q) => context.read<CartProvider>().setQty(item.key, q),
                );
                // narrow card: price on its own line above the stepper, so it stays full size
                if (c.maxWidth < 200) {
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    price,
                    const SizedBox(height: 8),
                    stepper,
                  ]);
                }
                return Row(children: [
                  Expanded(child: price),
                  const SizedBox(width: 8),
                  stepper,
                ]);
              }),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: AppColors.surfaceTint, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
      );
}

/// Sticky bottom bar on phones
class _CheckoutBar extends StatelessWidget {
  final double subtotal;
  const _CheckoutBar({required this.subtotal});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: AppColors.purple.withValues(alpha: 0.12), blurRadius: 20, offset: const Offset(0, -4))],
        ),
        child: Row(children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Subtotal', style: TextStyle(color: AppColors.muted, fontSize: 12)),
            GradientText(taka(subtotal), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: GradientButton(label: 'Checkout', icon: Icons.lock_rounded, onPressed: () => context.push('/checkout')),
          ),
        ]),
      );
}
