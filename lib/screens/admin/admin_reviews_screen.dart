import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/product.dart';
import '../../models/review.dart';
import '../../services/cloudinary_services.dart';
import '../../services/product_service.dart';
import '../../services/review_service.dart';
import '../../widgets/review_section.dart';
import '../../widgets/ui_kit.dart';
import 'admin_shell.dart';

/// Admin: all customer reviews in one place - who reviewed which product,
/// how many stars and what they wrote. Admin can delete a review.
class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({super.key});

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  final _service = ReviewService();
  late final Stream<List<Review>> _reviews = _service.watchAllProducts();
  late final Stream<List<Product>> _products = ProductService().watchAll();
  int? _stars; // null = all
  String _search = '';

  Future<void> _delete(Review r, String productName) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete review?'),
        content: Text('Remove ${r.userName}\'s ${r.rating}-star review of "$productName"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.delete(r.productId, r.userId);
      messenger.showSnackBar(const SnackBar(content: Text('Review deleted')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(cleanError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Product>>(
        stream: _products,
        builder: (context, prodSnap) {
          final products = {for (final p in prodSnap.data ?? const <Product>[]) p.id: p};
          return StreamBuilder<List<Review>>(
            stream: _reviews,
            builder: (context, snap) {
              final all = snap.data ?? const <Review>[];
              final stats = RatingStats.of(all);
              String nameOf(Review r) => products[r.productId]?.name ?? 'Deleted product';
              final side = Screen.isPhone(context) ? 12.0 : 20.0;

              final shown = all
                  .where((r) => _stars == null || r.rating == _stars)
                  .where((r) =>
                      _search.isEmpty ||
                      r.userName.toLowerCase().contains(_search) ||
                      r.comment.toLowerCase().contains(_search) ||
                      nameOf(r).toLowerCase().contains(_search))
                  .toList();

              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const AdminPageHeader(title: 'Reviews'),

                // ----- totals -----
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  // always 3 in a row; boxes switch to a compact layout on phones
                  child: LayoutBuilder(builder: (context, c) {
                    final w = (c.maxWidth - 20) / 3;
                    return Row(children: [
                      _StatBox(width: w, label: 'Reviews', value: '${stats.count}', icon: Icons.reviews_rounded),
                      const SizedBox(width: 10),
                      _StatBox(
                        width: w,
                        label: 'Average',
                        value: stats.count == 0 ? '-' : stats.average.toStringAsFixed(1),
                        icon: Icons.star_rounded,
                      ),
                      const SizedBox(width: 10),
                      _StatBox(
                        width: w,
                        label: 'Low (1-2 stars)',
                        value: '${stats.perStar[1]! + stats.perStar[2]!}',
                        icon: Icons.report_outlined,
                      ),
                    ]);
                  }),
                ),
                const SizedBox(height: 14),

                // ----- search + star filter -----
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by customer, product or comment',
                    ),
                    onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  ),
                ),
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: side, vertical: 8),
                    children: [
                      _chip('All (${stats.count})', _stars == null, () => setState(() => _stars = null)),
                      for (var s = 5; s >= 1; s--)
                        _chip('$s (${stats.perStar[s]})', _stars == s, () => setState(() => _stars = s), star: true),
                    ],
                  ),
                ),

                // ----- list -----
                Expanded(
                  child: snap.hasError
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text('Could not load reviews: ${cleanError(snap.error!)}',
                                textAlign: TextAlign.center, style: TextStyle(color: AppColors.dangerText)),
                          ),
                        )
                      : !snap.hasData
                          ? const Center(child: CircularProgressIndicator())
                          : shown.isEmpty
                              ? const EmptyState(
                                  icon: Icons.reviews_outlined,
                                  title: 'No reviews here',
                                  message: 'Reviews appear after customers rate products they received.',
                                )
                              : ListView.separated(
                                  padding: EdgeInsets.fromLTRB(side, 0, side, 40),
                                  itemCount: shown.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, i) {
                                    final r = shown[i];
                                    return _ReviewCard(
                                      review: r,
                                      product: products[r.productId],
                                      onDelete: () => _delete(r, nameOf(r)),
                                    );
                                  },
                                ),
                ),
              ]);
            },
          );
        },
      ),
    );
  }

  /// [star] = draw a star icon after the number ("5 ★ (2)"); the ★ text character
  /// was measured wrongly by the font and got cut off.
  Widget _chip(String label, bool selected, VoidCallback onTap, {bool star = false}) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: star
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(label.split(' ').first),
                  const Icon(Icons.star_rounded, size: 15, color: Color(0xFFFFB400)),
                  Text(' ${label.split(' ').skip(1).join(' ')}'),
                ])
              : Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: AppColors.purple,
          labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink),
          onSelected: (_) => onTap(),
        ),
      );
}

class _StatBox extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;
  const _StatBox({required this.width, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final compact = width < 170;
    final texts = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(value, style: TextStyle(fontSize: compact ? 18 : 20, fontWeight: FontWeight.w900, color: AppColors.ink)),
      ),
      Text(label,
          maxLines: compact ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: compact ? 11 : 12, color: AppColors.muted)),
    ]);
    return Container(
      width: width,
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(gradient: AppGradients.soft, borderRadius: BorderRadius.circular(16)),
      child: compact
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: AppColors.inkSoft, size: 20),
              const SizedBox(height: 4),
              texts,
            ])
          : Row(children: [
              Icon(icon, color: AppColors.inkSoft),
              const SizedBox(width: 10),
              Expanded(child: texts),
            ]),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;
  final Product? product;
  final VoidCallback onDelete;
  const _ReviewCard({required this.review, required this.product, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final r = review;
    final p = product;
    final image = (p != null && p.images.isNotEmpty) ? p.images.first : null;
    return Card(
      color: AppColors.surface,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // product row (tap -> open product page)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: p == null ? null : () => context.push('/product/${p.id}'),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: image == null
                      ? Container(color: AppColors.surfaceTint, child: Icon(Icons.image_outlined, color: AppColors.faint))
                      : CachedNetworkImage(imageUrl: CloudinaryService.thumb(image, width: 120), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(p?.name ?? 'Deleted product',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
              ),
              IconButton(
                tooltip: 'Delete review',
                icon: Icon(Icons.delete_outline_rounded, color: AppColors.dangerText),
                onPressed: onDelete,
              ),
            ]),
          ),
          Divider(height: 20, color: AppColors.border),
          // reviewer + rating
          Row(children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: AppColors.surfaceTint,
              child: Text(
                r.userName.trim().isEmpty ? '?' : r.userName.trim().characters.first.toUpperCase(),
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 13),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.userName,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  RatingStars(rating: r.rating.toDouble(), size: 16),
                  Text(shortDate(r.updatedAt ?? r.createdAt), style: TextStyle(color: AppColors.faint, fontSize: 11.5)),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Text(
            r.comment.isEmpty ? '(no comment, stars only)' : r.comment,
            style: TextStyle(
              height: 1.5,
              color: r.comment.isEmpty ? AppColors.faint : AppColors.text,
              fontStyle: r.comment.isEmpty ? FontStyle.italic : FontStyle.normal,
            ),
          ),
          if (r.orderId.isNotEmpty) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => context.go('/admin/orders/${r.orderId}'),
              child: Text('Order #${r.orderId.substring(0, r.orderId.length < 8 ? r.orderId.length : 8).toUpperCase()}',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ]),
      ),
    );
  }
}
