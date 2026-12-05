import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../core/utils/formatters.dart';
import '../models/product.dart';
import '../services/cloudinary_services.dart';
import 'ui_kit.dart';

class ProductCard extends StatelessWidget {
  final Product product;

  /// true (shoes): all sizes, sold-out crossed out. false (clothing): in-stock sizes only.
  final bool showAllSizes;

  /// Optional corner label, e.g. "Viewed" or "For you"
  final String? badge;

  const ProductCard({super.key, required this.product, this.showAllSizes = false, this.badge});

  bool get _hasRange {
    final prices = product.variants.map(product.priceOf).toSet();
    return prices.length > 1;
  }

  double get _minPrice {
    final prices = product.variants.map(product.priceOf).toList()..sort();
    return prices.isEmpty ? product.basePrice : prices.first;
  }

  @override
  Widget build(BuildContext context) {
    final soldOut = product.totalStock == 0;
    final lowStock = !soldOut && product.totalStock <= 3;

    return HoverLift(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          boxShadow: AppShadows.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push('/product/${product.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      product.images.isEmpty
                            ? Container(
                                decoration: const BoxDecoration(gradient: AppGradients.soft),
                                child: const Icon(Icons.image_outlined, color: AppColors.muted),
                              )
                            : CachedNetworkImage(
                                imageUrl: CloudinaryService.thumb(product.images.first, width: 500),
                                fit: BoxFit.cover,
                                placeholder: (_, _) => Container(decoration: const BoxDecoration(gradient: AppGradients.soft)),
                                errorWidget: (_, _, _) => const Icon(Icons.broken_image_outlined),
                              ),
                      if (soldOut)
                        Container(
                          color: Colors.white.withValues(alpha: 0.55),
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(color: AppColors.text, borderRadius: BorderRadius.circular(20)),
                            child: const Text('SOLD OUT',
                                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      if (badge != null)
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(badge!,
                                style: const TextStyle(color: AppColors.purple, fontSize: 11, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      if (lowStock)
                        Positioned(
                          left: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(gradient: AppGradients.pink, borderRadius: BorderRadius.circular(20)),
                            child: Text('Only ${product.totalStock} left',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            _SizeRow(product: product, showAll: showAllSizes),
                            const SizedBox(height: 4),
                            Row(children: [
                              if (_hasRange)
                                const Text('From ', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                              GradientText(
                                taka(_minPrice),
                                gradient: AppGradients.pink,
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                              ),
                            ]),
                          ],
                        ),
                      ),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: soldOut ? null : AppGradients.brand,
                          color: soldOut ? const Color(0xFFE6DDF0) : null,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small size chips on the card, e.g.  S  M  L  XL   or   40  41  ̶4̶2̶  43
class _SizeRow extends StatelessWidget {
  final Product product;
  final bool showAll;
  const _SizeRow({required this.product, required this.showAll});

  static const _maxShown = 5;

  @override
  Widget build(BuildContext context) {
    var sizes = product.sizeAvailability();
    if (!showAll) sizes = sizes.where((s) => s.available).toList();
    if (sizes.isEmpty) return const SizedBox(height: 2);

    final shown = sizes.take(_maxShown).toList();
    final extra = sizes.length - shown.length;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        height: 22,
        child: ListView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final s in shown) _chip(s.size, s.available),
            if (extra > 0)
              Center(
                child: Text('+$extra',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String size, bool available) => Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        constraints: const BoxConstraints(minWidth: 24),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: available ? AppColors.surfaceTint : const Color(0xFFF4F2F6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: available ? const Color(0xFFD9C7EE) : const Color(0xFFE6E2EA)),
        ),
        child: Text(
          size,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: available ? AppColors.purple : const Color(0xFFB5AEBD),
            decoration: available ? null : TextDecoration.lineThrough,
            decorationColor: const Color(0xFFB5AEBD),
            decorationThickness: 2,
          ),
        ),
      );
}
