import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/utils/formatters.dart';
import '../models/review.dart';
import '../providers/auth_provider.dart';
import '../services/review_service.dart';
import 'ui_kit.dart';

const starColor = Color(0xFFFFB400);

String _date(DateTime? d) {
  if (d == null) return '';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

String _initial(String name) => name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();

/// Row of 5 stars; supports halves (4.5 -> 4 full + 1 half)
class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  const RatingStars({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : (rating >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded),
            size: size,
            color: rating >= i - 0.5 ? starColor : AppColors.faint,
          ),
      ]);
}

/// Small "★★★★☆ 4.3 (12 reviews)" line shown under the product name
class RatingBadge extends StatefulWidget {
  final String productId;
  final VoidCallback? onTap;
  const RatingBadge({super.key, required this.productId, this.onTap});

  @override
  State<RatingBadge> createState() => _RatingBadgeState();
}

class _RatingBadgeState extends State<RatingBadge> {
  late final Stream<List<Review>> _stream = ReviewService().watch(widget.productId);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Review>>(
        stream: _stream,
        builder: (context, snap) {
          final stats = RatingStats.of(snap.data ?? const []);
          return InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                RatingStars(rating: stats.average, size: 18),
                const SizedBox(width: 8),
                Text(
                  stats.count == 0
                      ? 'No reviews yet'
                      : '${stats.average.toStringAsFixed(1)}  (${stats.count} review${stats.count == 1 ? '' : 's'})',
                  style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ]),
            ),
          );
        },
      );
}

// =====================================================================
// Product page: summary + swipeable review cards + "See all" sheet
// (read-only; customers write reviews from My Orders)
// =====================================================================

class ReviewSection extends StatefulWidget {
  final String productId;
  const ReviewSection({super.key, required this.productId});

  @override
  State<ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<ReviewSection> {
  late final Stream<List<Review>> _stream = ReviewService().watch(widget.productId);

  void _openAll(List<Review> reviews) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: AppColors.surface,
        constraints: const BoxConstraints(maxWidth: 720),
        builder: (_) => _AllReviewsSheet(productId: widget.productId, initial: reviews),
      );

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<AuthProvider, bool>((a) => a.isLoggedIn);
    return StreamBuilder<List<Review>>(
      stream: _stream,
      builder: (context, snap) {
        final reviews = snap.data ?? const <Review>[];
        final stats = RatingStats.of(reviews);

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Expanded(
              child: Text('Customer reviews', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            if (reviews.isNotEmpty)
              TextButton(
                onPressed: () => _openAll(reviews),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('See all ${stats.count}'),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ]),
              ),
          ]),
          const SizedBox(height: 10),

          if (snap.hasError)
            Text('Could not load reviews.', style: TextStyle(color: AppColors.dangerText))
          else if (!snap.hasData)
            const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)))
          else if (reviews.isEmpty)
            _EmptyReviews(loggedIn: loggedIn)
          else ...[
            RatingSummary(stats: stats),
            const SizedBox(height: 14),
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: reviews.length > 10 ? 11 : reviews.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => i == 10
                    ? _SeeAllCard(count: reviews.length, onTap: () => _openAll(reviews))
                    : _ReviewCard(review: reviews[i], onTap: () => _openAll(reviews)),
              ),
            ),
            const SizedBox(height: 10),
            _WriteHint(loggedIn: loggedIn),
          ],
        ]);
      },
    );
  }
}

/// Big average + 5..1 star bars
class RatingSummary extends StatelessWidget {
  final RatingStats stats;
  const RatingSummary({super.key, required this.stats});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(gradient: AppGradients.soft, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              const Icon(Icons.star_rounded, color: starColor, size: 30),
              const SizedBox(width: 4),
              Text(stats.average.toStringAsFixed(1),
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.ink, height: 1)),
            ]),
            const SizedBox(height: 6),
            Text('${stats.count} review${stats.count == 1 ? '' : 's'}',
                style: TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(width: 20),
          Expanded(
            child: Column(children: [
              for (var s = 5; s >= 1; s--)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    SizedBox(width: 22, child: Text('$s★', style: TextStyle(fontSize: 11.5, color: AppColors.muted))),
                    const SizedBox(width: 4),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: stats.count == 0 ? 0 : stats.perStar[s]! / stats.count,
                          minHeight: 7,
                          backgroundColor: AppColors.border,
                          valueColor: const AlwaysStoppedAnimation(starColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 22,
                      child: Text('${stats.perStar[s]}',
                          textAlign: TextAlign.right, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    ),
                  ]),
                ),
            ]),
          ),
        ]),
      );
}

/// One swipeable card on the product page
class _ReviewCard extends StatelessWidget {
  final Review review;
  final VoidCallback onTap;
  const _ReviewCard({required this.review, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = review;
    return HoverLift(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 250,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _Avatar(name: r.userName, radius: 17),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.userName,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(_date(r.createdAt), style: TextStyle(color: AppColors.faint, fontSize: 11)),
                ]),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              RatingStars(rating: r.rating.toDouble(), size: 16),
              const Spacer(),
              Icon(Icons.verified_rounded, size: 14, color: Colors.green.shade400),
              const SizedBox(width: 3),
              Text('Verified', style: TextStyle(fontSize: 11, color: AppColors.muted)),
            ]),
            const SizedBox(height: 8),
            Expanded(
              child: Text(
                r.comment.isEmpty ? 'Rated ${r.rating} star${r.rating == 1 ? '' : 's'}' : '“${r.comment}”',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  height: 1.45,
                  fontSize: 13.5,
                  color: r.comment.isEmpty ? AppColors.faint : AppColors.text,
                  fontStyle: r.comment.isEmpty ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SeeAllCard extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _SeeAllCard({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 130,
          decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text('See all\n$count reviews',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ]),
        ),
      );
}

class _Avatar extends StatelessWidget {
  final String name;
  final double radius;
  const _Avatar({required this.name, this.radius = 18});

  @override
  Widget build(BuildContext context) => Container(
        width: radius * 2,
        height: radius * 2,
        alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.pink),
        child: Text(_initial(name),
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: radius * 0.9)),
      );
}

class _EmptyReviews extends StatelessWidget {
  final bool loggedIn;
  const _EmptyReviews({required this.loggedIn});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: AppGradients.soft, borderRadius: BorderRadius.circular(18)),
        child: Column(children: [
          RatingStars(rating: 0, size: 26),
          const SizedBox(height: 8),
          const Text('No reviews yet', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Bought this item? Rate it from My Orders after it\'s delivered.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 13)),
          if (loggedIn) ...[
            const SizedBox(height: 6),
            TextButton(onPressed: () => context.push('/orders'), child: const Text('Go to My Orders')),
          ],
        ]),
      );
}

class _WriteHint extends StatelessWidget {
  final bool loggedIn;
  const _WriteHint({required this.loggedIn});

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(Icons.rate_review_outlined, size: 18, color: AppColors.inkSoft),
        const SizedBox(width: 8),
        Expanded(
          child: Text('Bought this? Rate it from My Orders.',
              style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
        ),
        if (loggedIn)
          TextButton(onPressed: () => context.push('/orders'), child: const Text('My Orders')),
      ]);
}

/// Bottom sheet: every review, filter by stars. Admin can delete.
class _AllReviewsSheet extends StatefulWidget {
  final String productId;
  final List<Review> initial;
  const _AllReviewsSheet({required this.productId, required this.initial});

  @override
  State<_AllReviewsSheet> createState() => _AllReviewsSheetState();
}

class _AllReviewsSheetState extends State<_AllReviewsSheet> {
  late final Stream<List<Review>> _stream = ReviewService().watch(widget.productId);
  int? _stars;

  Future<void> _delete(Review r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete review?'),
        content: Text('Remove ${r.userName}\'s review?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ReviewService().delete(widget.productId, r.userId);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(cleanError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<AuthProvider, bool>((a) => a.isAdmin);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) => StreamBuilder<List<Review>>(
        stream: _stream,
        initialData: widget.initial,
        builder: (context, snap) {
          final all = snap.data ?? const <Review>[];
          final stats = RatingStats.of(all);
          final shown = all.where((r) => _stars == null || r.rating == _stars).toList();
          return ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            children: [
              const Text('All reviews', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
              const SizedBox(height: 12),
              RatingSummary(stats: stats),
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  _chip('All (${stats.count})', _stars == null, () => setState(() => _stars = null)),
                  for (var s = 5; s >= 1; s--)
                    _chip('$s (${stats.perStar[s]})', _stars == s, () => setState(() => _stars = s), star: true),
                ]),
              ),
              const SizedBox(height: 6),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('No reviews with this rating.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                ),
              for (final r in shown)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _Avatar(name: r.userName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(r.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Text(_date(r.createdAt), style: TextStyle(color: AppColors.faint, fontSize: 11.5)),
                          if (isAdmin)
                            IconButton(
                              tooltip: 'Delete review (admin)',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.dangerText),
                              onPressed: () => _delete(r),
                            ),
                        ]),
                        const SizedBox(height: 3),
                        RatingStars(rating: r.rating.toDouble(), size: 15),
                        if (r.comment.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(r.comment, style: const TextStyle(height: 1.5)),
                        ],
                      ]),
                    ),
                  ]),
                ),
            ],
          );
        },
      ),
    );
  }

  // star: show a star icon after the number (the ★ text character got clipped in chips)
  Widget _chip(String label, bool selected, VoidCallback onTap, {bool star = false}) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: star
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(label.split(' ').first),
                  const Icon(Icons.star_rounded, size: 15, color: starColor),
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

// =====================================================================
// My Orders: "Rate" button per delivered item + the review editor sheet
// =====================================================================

/// Shows "Rate" (not reviewed yet) or "★ 4 · Edit" (already reviewed) for one
/// item of a DELIVERED order. Tapping opens the review editor.
class RateItemButton extends StatefulWidget {
  final String productId;
  final String productName;
  final String orderId;
  const RateItemButton({super.key, required this.productId, required this.productName, required this.orderId});

  @override
  State<RateItemButton> createState() => _RateItemButtonState();
}

class _RateItemButtonState extends State<RateItemButton> {
  Stream<Review?>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.read<AuthProvider>().user?.uid;
    if (_stream == null && uid != null) _stream = ReviewService().watchMine(widget.productId, uid);
  }

  @override
  Widget build(BuildContext context) {
    if (_stream == null) return const SizedBox.shrink();
    return StreamBuilder<Review?>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));
        }
        final mine = snap.data;
        void open() => showReviewEditor(
              context,
              productId: widget.productId,
              productName: widget.productName,
              orderId: widget.orderId,
              existing: mine,
            );
        if (mine == null) {
          return FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              backgroundColor: AppColors.pink,
            ),
            onPressed: open,
            icon: const Icon(Icons.star_rounded, size: 18),
            label: const Text('Rate'),
          );
        }
        return OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12)),
          onPressed: open,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.star_rounded, size: 16, color: starColor),
            const SizedBox(width: 3),
            Text('${mine.rating} · Edit'),
          ]),
        );
      },
    );
  }
}

Future<void> showReviewEditor(
  BuildContext context, {
  required String productId,
  required String productName,
  required String orderId,
  Review? existing,
}) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheetContext) => Padding(
        // keep the comment box above the keyboard
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: _ReviewEditor(productId: productId, productName: productName, orderId: orderId, existing: existing),
      ),
    );

class _ReviewEditor extends StatefulWidget {
  final String productId;
  final String productName;
  final String orderId;
  final Review? existing;
  const _ReviewEditor({required this.productId, required this.productName, required this.orderId, this.existing});

  @override
  State<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<_ReviewEditor> {
  late int _rating = widget.existing?.rating ?? 0;
  late final _comment = TextEditingController(text: widget.existing?.comment ?? '');
  bool _saving = false;
  String? _error;

  static const _words = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_rating == 0) {
      setState(() => _error = 'Please tap a star to rate.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    var name = auth.profile?.name ?? auth.user?.displayName ?? '';
    if (name.length > 60) name = name.substring(0, 60);
    try {
      await ReviewService().save(
        productId: widget.productId,
        orderId: widget.orderId,
        userName: name,
        rating: _rating,
        comment: _comment.text,
        isNew: widget.existing == null,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Thanks for your review!')));
    } catch (e) {
      if (mounted) setState(() => _error = cleanError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete your review?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ReviewService().delete(widget.productId, context.read<AuthProvider>().user!.uid);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = cleanError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(editing ? 'Edit your review' : 'Rate this product',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4),
        Text(widget.productName, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        // star size follows the sheet width so 5 stars always fit (no overflow on small phones)
        LayoutBuilder(builder: (context, c) {
          final star = ((c.maxWidth / 5) - 14).clamp(26.0, 40.0);
          return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (var i = 1; i <= 5; i++)
              Tooltip(
                message: '$i star${i == 1 ? '' : 's'}',
                child: InkResponse(
                  radius: star * 0.75,
                  onTap: _saving ? null : () => setState(() => _rating = i),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: AnimatedScale(
                      scale: i <= _rating ? 1.12 : 1,
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: star,
                        color: i <= _rating ? starColor : AppColors.faint,
                      ),
                    ),
                  ),
                ),
              ),
          ]);
        }),
        SizedBox(
          height: 22,
          child: Text(_words[_rating],
              textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.inkSoft)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _comment,
          maxLength: 500,
          minLines: 3,
          maxLines: 6,
          enabled: !_saving,
          decoration: const InputDecoration(hintText: 'What did you like or dislike? Fit, quality, color... (optional)'),
        ),
        if (_error != null) ...[
          Text(_error!, style: TextStyle(color: AppColors.dangerText)),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 4),
        GradientButton(
          label: editing ? 'Save changes' : 'Submit review',
          icon: Icons.send_rounded,
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
        if (editing) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _saving ? null : _delete,
            icon: Icon(Icons.delete_outline_rounded, color: AppColors.dangerText),
            label: Text('Delete my review', style: TextStyle(color: AppColors.dangerText)),
          ),
        ],
      ]),
    );
  }
}
