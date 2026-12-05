import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../providers/cart_provider.dart';
import '../../providers/history_provider.dart';
import '../../services/category_service.dart';
import '../../services/cloudinary_services.dart';
import '../../services/product_service.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/review_section.dart';
import '../../widgets/shop_app_bar.dart';
import '../../widgets/ui_kit.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final Stream<Product?> _stream = ProductService().watchById(widget.productId);
  // categoryId -> show all sizes (shoes) or only in-stock sizes (clothing)
  Map<String, bool> _showAll = const {};
  StreamSubscription<List<Category>>? _catSub;
  final _reviewsKey = GlobalKey(); // tap the stars under the name -> scroll to reviews

  @override
  void initState() {
    super.initState();
    _catSub = CategoryService().watchAll().listen((cats) {
      if (mounted) setState(() => _showAll = {for (final c in cats) c.id: c.showAllSizes});
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _catSub?.cancel();
    super.dispose();
  }
  String? _size;
  String? _color;
  int _qty = 1;
  bool _initialised = false;

  /// Pick the first in-stock variant once the product loads
  void _initSelection(Product p) {
    if (_initialised) return;
    _initialised = true;
    // remember for "Just for you" (after this frame, not during build)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<HistoryProvider>().addViewed(p.id);
    });
    final first = p.variants.where((v) => v.stock > 0).firstOrNull ?? p.variants.firstOrNull;
    _size = first?.size;
    _color = first?.color;
  }

  Variant? _selected(Product p) {
    for (final v in p.variants) {
      if (v.size == _size && v.color == _color) return v;
    }
    return null;
  }

  void _selectSize(Product p, String size) {
    setState(() {
      _size = size;
      _qty = 1;
      // keep color if that combination exists, otherwise switch to an available color
      final forSize = p.variants.where((v) => v.size == size).toList();
      if (!forSize.any((v) => v.color == _color)) {
        _color = (forSize.where((v) => v.stock > 0).firstOrNull ?? forSize.first).color;
      }
    });
  }

  /// [silent] = no message (used by "Buy now", which goes straight to checkout)
  bool _addToCart(Product p, Variant v, {bool silent = false}) {
    final ok = context.read<CartProvider>().add(p, v, qty: _qty);
    if (silent && ok) return ok;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final bar = messenger.showSnackBar(SnackBar(
      duration: const Duration(milliseconds: 2500),
      content: Row(children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.info_outline_rounded, color: Colors.white),
        const SizedBox(width: 10),
        Expanded(child: Text(ok ? 'Added to cart' : 'You already have all available stock in your cart')),
      ]),
      action: ok
          ? SnackBarAction(label: 'VIEW CART', textColor: AppColors.pinkLight, onPressed: () => context.push('/cart'))
          : null,
    ));
    // Newer Flutter keeps snack bars that have a button open until tapped;
    // close it ourselves after 2.5 seconds.
    Future.delayed(const Duration(milliseconds: 2500), bar.close);
    return ok;
  }

  void _buyNow(Product p, Variant v) {
    final cart = context.read<CartProvider>();
    final already = cart.items.any((i) => i.productId == p.id && i.variantId == v.id);
    if (already || _addToCart(p, v, silent: true)) context.push('/checkout');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Product?>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError || (snap.connectionState == ConnectionState.active && snap.data == null)) {
          return const Scaffold(appBar: ShopAppBar(), body: _NotAvailable());
        }
        if (!snap.hasData) {
          return const Scaffold(appBar: ShopAppBar(), body: Center(child: CircularProgressIndicator()));
        }
        final p = snap.data!;
        if (!p.isActive || p.variants.isEmpty) {
          return const Scaffold(appBar: ShopAppBar(), body: _NotAvailable());
        }
        _initSelection(p);

        final wide = MediaQuery.sizeOf(context).width >= 800;
        final variant = _selected(p);
        final canBuy = variant != null && variant.stock > 0;
        final gallery = _Gallery(key: ValueKey(p.id), images: p.images);

        return Scaffold(
          appBar: ShopAppBar(title: p.name),
          bottomNavigationBar: wide ? null : _BuyBar(
            price: variant != null ? p.priceOf(variant) : p.basePrice,
            enabled: canBuy,
            onAdd: canBuy ? () => _addToCart(p, variant) : null,
            onBuy: canBuy ? () => _buyNow(p, variant) : null,
          ),
          body: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1150),
                child: wide
                    ? Padding(
                        padding: const EdgeInsets.all(28),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(
                            child: FadeSlideIn(
                              child: ClipRRect(borderRadius: BorderRadius.circular(28), child: gallery),
                            ),
                          ),
                          const SizedBox(width: 36),
                          Expanded(
                            child: FadeSlideIn(
                              delay: const Duration(milliseconds: 120),
                              child: SoftCard(padding: const EdgeInsets.all(24), child: _details(p, showButtons: true)),
                            ),
                          ),
                        ]),
                      )
                    : Column(children: [
                        // on tablets / narrow browser windows keep the photo a sensible size
                        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: gallery)),
                        // Details sheet slides up under the photos
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: FadeSlideIn(
                            child: Container(
                              width: double.infinity,
                              // extra bottom space so the last section isn't hidden behind the buy bar
                              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                                boxShadow: AppShadows.card,
                              ),
                              child: _details(p, showButtons: false),
                            ),
                          ),
                        ),
                      ]),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _details(Product p, {required bool showButtons}) {
    final variant = _selected(p);
    final showAll = _showAll[p.categoryId] ?? false;
    // Shoes: every size (sold-out crossed out). Clothing: only sizes in stock.
    final sizes = p.sizeAvailability().where((s) => showAll || s.available || s.size == _size).toList();
    final colorsForSize = p.variants.where((v) => v.size == _size).toList();
    final price = variant != null ? p.priceOf(variant) : p.basePrice;
    final stock = variant?.stock ?? 0;
    final canBuy = variant != null && stock > 0;

    final dark = AppColors.isDark;
    final stockColor = !canBuy
        ? (dark ? Colors.red.shade300 : Colors.red.shade600)
        : (stock <= 3
            ? (dark ? Colors.orange.shade300 : Colors.orange.shade800)
            : (dark ? Colors.green.shade300 : Colors.green.shade600));
    final stockText = !canBuy ? 'Out of stock' : (stock <= 3 ? 'Hurry! Only $stock left' : 'In stock');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.2)),
        const SizedBox(height: 4),
        RatingBadge(
          productId: p.id,
          onTap: () {
            final ctx = _reviewsKey.currentContext;
            if (ctx != null) {
              Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
            }
          },
        ),
        const SizedBox(height: 6),
        Row(children: [
          GradientText(taka(price),
              gradient: AppGradients.pink, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: stockColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.circle, size: 8, color: stockColor),
              const SizedBox(width: 6),
              Text(stockText, style: TextStyle(color: stockColor, fontWeight: FontWeight.w700, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 22),

        // ----- size -----
        if (sizes.isNotEmpty) ...[
          Row(children: [
            const Text('Size', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(width: 8),
            Text(showAll ? '(crossed out = sold out)' : '(available sizes)',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final s in sizes)
              _OptionPill(
                label: s.size,
                selected: s.size == _size,
                available: s.available,
                onTap: () => _selectSize(p, s.size),
              ),
          ]),
          const SizedBox(height: 20),
        ],

        // ----- color -----
        const Text('Color', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final v in colorsForSize)
            _OptionPill(
              label: v.color,
              selected: v.color == _color,
              available: v.stock > 0,
              onTap: () => setState(() {
                _color = v.color;
                _qty = 1;
              }),
            ),
        ]),
        const SizedBox(height: 20),

        if (canBuy) ...[
          const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 10),
          QuantityStepper(value: _qty.clamp(1, stock), max: stock, onChanged: (q) => setState(() => _qty = q)),
          const SizedBox(height: 22),
        ],

        if (showButtons) ...[
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: canBuy ? () => _addToCart(p, variant) : null,
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: const Text('Add to cart'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GradientButton(
                label: 'Buy now',
                icon: Icons.flash_on_rounded,
                height: 50,
                onPressed: canBuy ? () => _buyNow(p, variant) : null,
              ),
            ),
          ]),
          const SizedBox(height: 18),
        ],

        // ----- perks -----
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(gradient: AppGradients.soft, borderRadius: BorderRadius.circular(16)),
          child: const Column(children: [
            _Perk(icon: Icons.payments_rounded, text: 'Cash on Delivery: pay when you receive'),
            SizedBox(height: 10),
            _Perk(icon: Icons.local_shipping_rounded, text: 'Delivery inside & outside Dhaka'),
          ]),
        ),

        if (p.description.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Text('Description', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          Text(p.description, style: TextStyle(height: 1.6, color: AppColors.muted, fontSize: 14.5)),
        ],

        // ----- reviews -----
        const SizedBox(height: 26),
        KeyedSubtree(key: _reviewsKey, child: ReviewSection(productId: p.id)),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Sticky bottom bar on phones: price + Add to cart + Buy now
class _BuyBar extends StatelessWidget {
  final double price;
  final bool enabled;
  final VoidCallback? onAdd;
  final VoidCallback? onBuy;
  const _BuyBar({required this.price, required this.enabled, this.onAdd, this.onBuy});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(
          color: AppColors.surface,
          // straight top with a thin line + shadow so it clearly sits above the page
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: (AppColors.isDark ? Colors.black : AppColors.purple).withValues(alpha: AppColors.isDark ? 0.45 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: enabled ? AppColors.ink : AppColors.border, width: 1.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: IconButton(
              tooltip: 'Add to cart',
              onPressed: onAdd,
              icon: Icon(Icons.add_shopping_cart_rounded, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GradientButton(
              label: enabled ? 'Buy now · ${taka(price)}' : 'Out of stock',
              icon: enabled ? Icons.flash_on_rounded : null,
              onPressed: onBuy,
            ),
          ),
        ]),
      );
}

class _Perk extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Perk({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 20, color: AppColors.inkSoft),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
      ]);
}

/// Size / color choice. Selected = gradient pill; unavailable = crossed out.
class _OptionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool available;
  final VoidCallback onTap;
  const _OptionPill({required this.label, required this.selected, required this.available, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: selected ? AppGradients.brand : null,
            color: selected ? null : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? Colors.transparent : AppColors.border, width: 1.5),
            boxShadow: selected ? AppShadows.glow : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : (available ? AppColors.ink : AppColors.faint),
              decoration: available ? null : TextDecoration.lineThrough,
            ),
          ),
        ),
      );
}

/// Photo slideshow: auto-plays every 4 s, swipe/drag (touch AND mouse),
/// arrow buttons, dots and clickable thumbnails. Auto-play stops as soon as
/// the customer touches it, so it never fights the user.
class _Gallery extends StatefulWidget {
  final List<String> images;
  const _Gallery({super.key, required this.images});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  int get _count => widget.images.length;

  @override
  void initState() {
    super.initState();
    if (_count > 1) {
      _timer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!mounted || !_controller.hasClients) return;
        _animateTo((_index + 1) % _count);
      });
    }
  }

  void _stopAutoPlay() {
    _timer?.cancel();
    _timer = null;
  }

  void _animateTo(int i) =>
      _controller.animateToPage(i, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);

  void _goTo(int i) {
    _stopAutoPlay();
    _animateTo(i);
  }

  @override
  void dispose() {
    _stopAutoPlay();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_count == 0) {
      return AspectRatio(aspectRatio: 1, child: ColoredBox(color: AppColors.surfaceTint, child: Icon(Icons.image)));
    }

    return Column(children: [
      AspectRatio(
        aspectRatio: 1,
        child: Stack(children: [
          Positioned.fill(
            child: Listener(
              onPointerDown: (_) => _stopAutoPlay(),
              child: ScrollConfiguration(
                // Flutter web ignores mouse dragging by default; allow it so desktop users can drag too
                behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                }),
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _count,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => CachedNetworkImage(
                    imageUrl: CloudinaryService.thumb(widget.images[i], width: 1000),
                    fit: BoxFit.cover,
                    placeholder: (_, _) => ColoredBox(color: AppColors.surfaceTint),
                    errorWidget: (_, _, _) => const Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
          ),
          if (_count > 1) ...[
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(child: _ArrowButton(icon: Icons.chevron_left, onTap: () => _goTo((_index - 1 + _count) % _count))),
            ),
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(child: _ArrowButton(icon: Icons.chevron_right, onTap: () => _goTo((_index + 1) % _count))),
            ),
            Positioned(
              right: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                child: Text('${_index + 1} / $_count', style: const TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ),
          ],
        ]),
      ),
      if (_count > 1) ...[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.pink : AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
        ),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _count,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => _goTo(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: i == _index ? AppColors.pink : Colors.transparent, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: CachedNetworkImage(
                    imageUrl: CloudinaryService.thumb(widget.images[i], width: 150),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: 0.85),
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, color: AppColors.purple)),
        ),
      );
}

class _NotAvailable extends StatelessWidget {
  const _NotAvailable();

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.search_off_rounded,
        title: 'This product is not available',
        message: 'It may be sold out or removed.',
        actionLabel: 'Back to shop',
        onAction: () => context.go('/'),
      );
}
