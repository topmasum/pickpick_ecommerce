import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../models/review.dart';
import '../../services/analytics_service.dart';
import '../../services/cloudinary_services.dart';
import '../../services/product_service.dart';
import '../../services/review_service.dart';
import '../../widgets/ui_kit.dart';
import 'admin_shell.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Admin: sales per day (month), sales per month (year), top-selling,
/// best-rated and worst-rated products.
/// Sales = confirmed + shipped + delivered orders, product prices only (no delivery charge).
class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  final _analytics = AnalyticsService();
  late final Stream<List<Product>> _products = ProductService().watchAll();
  late final Stream<List<Review>> _reviews = ReviewService().watchAllProducts();

  late int _year = DateTime.now().year;
  late int _month = DateTime.now().month; // 1..12
  late Stream<List<ShopOrder>> _orders = _analytics.ordersOfYear(_year);
  bool _topByYear = false; // top products: selected month or whole year

  void _setMonth(int year, int month) {
    setState(() {
      if (year != _year) _orders = _analytics.ordersOfYear(year);
      _year = year;
      _month = month;
    });
  }

  void _prevMonth() => _month == 1 ? _setMonth(_year - 1, 12) : _setMonth(_year, _month - 1);
  void _nextMonth() => _month == 12 ? _setMonth(_year + 1, 1) : _setMonth(_year, _month + 1);
  bool get _isCurrentOrFuture {
    final now = DateTime.now();
    return _year > now.year || (_year == now.year && _month >= now.month);
  }

  @override
  Widget build(BuildContext context) {
    final phone = Screen.isPhone(context);
    return Scaffold(
      body: StreamBuilder<List<Product>>(
        stream: _products,
        builder: (context, prodSnap) {
          final products = {for (final p in prodSnap.data ?? const <Product>[]) p.id: p};
          return StreamBuilder<List<ShopOrder>>(
            stream: _orders,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('Could not load orders: ${cleanError(snap.error!)}'));
              }
              final yearSales = (snap.data ?? const <ShopOrder>[]).where(countsAsSale).toList();
              final monthSales = yearSales.where((o) => o.createdAt?.month == _month).toList();

              return ListView(
                padding: const EdgeInsets.only(bottom: 40),
                children: [
                  const AdminPageHeader(title: 'Analytics'),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: phone ? 12 : 20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // ----- month picker -----
                      Row(children: [
                        IconButton.filledTonal(onPressed: _prevMonth, icon: const Icon(Icons.chevron_left_rounded)),
                        Expanded(
                          child: Text('${_monthsLong[_month - 1]} $_year',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                        ),
                        IconButton.filledTonal(
                          onPressed: _isCurrentOrFuture ? null : _nextMonth,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      if (!snap.hasData)
                        const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
                      else ...[
                        _Totals(orders: monthSales),
                        const SizedBox(height: 16),
                        _DailyChart(orders: monthSales, year: _year, month: _month),
                        const SizedBox(height: 16),
                        _YearChart(orders: yearSales, year: _year, selectedMonth: _month, onPickMonth: (m) => _setMonth(_year, m)),
                        const SizedBox(height: 16),
                        _TopSelling(
                          orders: _topByYear ? yearSales : monthSales,
                          products: products,
                          periodLabel: _topByYear ? '$_year' : '${_months[_month - 1]} $_year',
                          byYear: _topByYear,
                          onToggle: (v) => setState(() => _topByYear = v),
                        ),
                        const SizedBox(height: 16),
                        StreamBuilder<List<Review>>(
                          stream: _reviews,
                          builder: (context, rSnap) => _Ratings(
                            reviews: rSnap.data ?? const [],
                            products: products,
                            error: rSnap.hasError,
                          ),
                        ),
                      ],
                    ]),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- totals

class _Totals extends StatelessWidget {
  final List<ShopOrder> orders;
  const _Totals({required this.orders});

  @override
  Widget build(BuildContext context) {
    final sales = orders.fold<double>(0, (s, o) => s + o.subtotal);
    final items = orders.fold<int>(0, (s, o) => s + o.items.fold<int>(0, (a, i) => a + i.qty));
    final avg = orders.isEmpty ? 0 : sales / orders.length;
    return LayoutBuilder(builder: (context, c) {
      final perRow = c.maxWidth >= 760 ? 4 : 2;
      final gap = c.maxWidth < 400 ? 10.0 : 12.0;
      final w = (c.maxWidth - gap * (perRow - 1)) / perRow;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        _Stat(width: w, label: 'Sales (products)', value: taka(sales), icon: Icons.payments_rounded, gradient: AppGradients.brand),
        _Stat(width: w, label: 'Orders', value: '${orders.length}', icon: Icons.receipt_long_rounded, gradient: AppGradients.pink),
        _Stat(
          width: w,
          label: 'Items sold',
          value: '$items',
          icon: Icons.shopping_bag_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF00A6A6), Color(0xFF3DD6C6)]),
        ),
        _Stat(
          width: w,
          label: 'Avg. order',
          value: taka(avg),
          icon: Icons.trending_up_rounded,
          gradient: const LinearGradient(colors: [Color(0xFFFF8A00), Color(0xFFFFB648)]),
        ),
      ]);
    });
  }
}

class _Stat extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Gradient gradient;
  const _Stat({required this.width, required this.label, required this.value, required this.icon, required this.gradient});

  @override
  Widget build(BuildContext context) {
    final compact = width < 190; // phones: icon on top, text full width underneath
    final valueText = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(value, style: TextStyle(color: Colors.white, fontSize: compact ? 18 : 20, fontWeight: FontWeight.w900)),
    );
    final labelText = Text(label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.white70, fontSize: compact ? 11.5 : 12, fontWeight: FontWeight.w600));
    return Container(
      width: width,
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(18)),
      child: compact
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(height: 6),
              valueText,
              labelText,
            ])
          : Row(children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [valueText, labelText])),
            ]),
    );
  }
}

// ---------------------------------------------------------------- charts

class _ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  const _ChartCard({required this.title, this.subtitle, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.text)),
      if (subtitle != null) Text(subtitle!, style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
    ]);
    return SoftCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(Screen.isPhone(context) ? 14 : 16),
      child: LayoutBuilder(
        builder: (context, c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (trailing == null || c.maxWidth >= 380)
            Row(children: [Expanded(child: heading), ?trailing])
          else ...[
            heading, // narrow: title first, then the switch on its own line
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerLeft, child: trailing),
          ],
          const SizedBox(height: 14),
          child,
        ]),
      ),
    );
  }
}

/// Simple bar chart made from widgets (no chart package). Hover / long-press a bar for details.
class _Bars extends StatelessWidget {
  final List<double> values;
  final List<String> labels; // label under each bar ('' = none)
  final List<String> tips; // tooltip per bar
  final int? highlight; // index drawn in pink
  final ValueChanged<int>? onTap;
  final double height;
  const _Bars({
    required this.values,
    required this.labels,
    required this.tips,
    this.highlight,
    this.onTap,
    this.height = 170,
  });

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, math.max);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: Text(maxV == 0 ? 'No sales' : 'max ${taka(maxV)}', style: TextStyle(fontSize: 11, color: AppColors.faint)),
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: height,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Tooltip(
                message: tips[i],
                // tap shows details; on the year chart tap opens the month, so long-press shows details
                triggerMode: onTap == null ? TooltipTriggerMode.tap : TooltipTriggerMode.longPress,
                child: GestureDetector(
                  onTap: onTap == null ? null : () => onTap!(i),
                  child: Container(
                    color: Colors.transparent, // whole column is tappable
                    alignment: Alignment.bottomCenter,
                    padding: EdgeInsets.symmetric(horizontal: values.length > 20 ? 1 : 4),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      height: maxV == 0 ? 3 : math.max(3, height * values[i] / maxV),
                      decoration: BoxDecoration(
                        gradient: values[i] == 0
                            ? null
                            : (i == highlight ? AppGradients.pink : AppGradients.brand),
                        color: values[i] == 0 ? AppColors.border : null,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 6),
      LayoutBuilder(builder: (context, c) {
        // "Jan Feb Mar" -> "J F M" when each bar is narrower than ~30 px
        final tight = values.isNotEmpty && c.maxWidth / values.length < 30;
        return Row(children: [
        for (final raw in labels)
          Expanded(
            child: Text(tight && raw.length > 2 ? raw[0] : raw,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.visible,
                softWrap: false,
                style: TextStyle(fontSize: 10.5, color: AppColors.muted)),
          ),
        ]);
      }),
    ]);
  }
}

class _DailyChart extends StatelessWidget {
  final List<ShopOrder> orders;
  final int year;
  final int month;
  const _DailyChart({required this.orders, required this.year, required this.month});

  @override
  Widget build(BuildContext context) {
    final days = DateTime(year, month + 1, 0).day;
    final sales = List<double>.filled(days, 0);
    final counts = List<int>.filled(days, 0);
    for (final o in orders) {
      final d = o.createdAt;
      if (d == null) continue;
      sales[d.day - 1] += o.subtotal;
      counts[d.day - 1]++;
    }
    final now = DateTime.now();
    final today = (now.year == year && now.month == month) ? now.day - 1 : null;
    final best = sales.indexed.fold<(int, double)>((-1, 0), (b, e) => e.$2 > b.$2 ? e : b);
    return _ChartCard(
      title: 'Daily sales',
      subtitle: best.$1 < 0
          ? 'No confirmed sales this month'
          : 'Best day: ${best.$1 + 1} ${_months[month - 1]} (${taka(best.$2)})',
      child: _Bars(
        values: sales,
        height: Screen.isPhone(context) ? 140 : 180, // shorter charts on phones
        highlight: today,
        labels: [for (var d = 1; d <= days; d++) (d == 1 || d % 5 == 0) ? '$d' : ''],
        tips: [
          for (var d = 1; d <= days; d++)
            '$d ${_months[month - 1]}: ${taka(sales[d - 1])} · ${counts[d - 1]} order${counts[d - 1] == 1 ? '' : 's'}',
        ],
      ),
    );
  }
}

class _YearChart extends StatelessWidget {
  final List<ShopOrder> orders;
  final int year;
  final int selectedMonth;
  final ValueChanged<int> onPickMonth;
  const _YearChart({required this.orders, required this.year, required this.selectedMonth, required this.onPickMonth});

  @override
  Widget build(BuildContext context) {
    final sales = List<double>.filled(12, 0);
    final counts = List<int>.filled(12, 0);
    for (final o in orders) {
      final d = o.createdAt;
      if (d == null) continue;
      sales[d.month - 1] += o.subtotal;
      counts[d.month - 1]++;
    }
    final total = sales.fold<double>(0, (a, b) => a + b);
    final orderCount = counts.fold<int>(0, (a, b) => a + b);
    return _ChartCard(
      title: 'Yearly overview · $year',
      subtitle: '${taka(total)} from $orderCount orders · tap a month to open it',
      child: _Bars(
        values: sales,
        height: Screen.isPhone(context) ? 140 : 180, // shorter charts on phones
        highlight: selectedMonth - 1,
        onTap: (i) => onPickMonth(i + 1),
        labels: _months, // shortened automatically by _Bars when space is tight
        tips: [
          for (var m = 0; m < 12; m++)
            '${_monthsLong[m]}: ${taka(sales[m])} · ${counts[m]} order${counts[m] == 1 ? '' : 's'}',
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- top selling

class _TopSelling extends StatelessWidget {
  final List<ShopOrder> orders;
  final Map<String, Product> products;
  final String periodLabel;
  final bool byYear;
  final ValueChanged<bool> onToggle;
  const _TopSelling({
    required this.orders,
    required this.products,
    required this.periodLabel,
    required this.byYear,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final qty = <String, int>{};
    final revenue = <String, double>{};
    final names = <String, String>{};
    for (final o in orders) {
      for (final i in o.items) {
        qty[i.productId] = (qty[i.productId] ?? 0) + i.qty;
        revenue[i.productId] = (revenue[i.productId] ?? 0) + i.lineTotal;
        names[i.productId] = i.name; // name at time of order (works even if product was deleted)
      }
    }
    final ranked = qty.keys.toList()..sort((a, b) => qty[b]!.compareTo(qty[a]!));
    final top = ranked.take(5).toList();
    final maxQty = top.isEmpty ? 1 : qty[top.first]!;

    return _ChartCard(
      title: 'Best-selling products',
      subtitle: periodLabel,
      trailing: SegmentedButton<bool>(
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: const [
          ButtonSegment(value: false, label: Text('Month')),
          ButtonSegment(value: true, label: Text('Year')),
        ],
        selected: {byYear},
        onSelectionChanged: (v) => onToggle(v.first),
      ),
      child: top.isEmpty
          ? Text('No sales in this period yet.', style: TextStyle(color: AppColors.muted))
          : Column(children: [
              for (final (rank, id) in top.indexed)
                _ProductRow(
                  rank: rank + 1,
                  product: products[id],
                  fallbackName: names[id] ?? 'Product',
                  productId: id,
                  trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${qty[id]} sold', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                    Text(taka(revenue[id]!), style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                  bar: qty[id]! / maxQty,
                ),
            ]),
    );
  }
}

// ---------------------------------------------------------------- ratings

class _Ratings extends StatelessWidget {
  final List<Review> reviews;
  final Map<String, Product> products;
  final bool error;
  const _Ratings({required this.reviews, required this.products, required this.error});

  @override
  Widget build(BuildContext context) {
    final byProduct = <String, List<Review>>{};
    for (final r in reviews) {
      if (r.productId.isEmpty) continue;
      byProduct.putIfAbsent(r.productId, () => []).add(r);
    }
    final stats = {for (final e in byProduct.entries) e.key: RatingStats.of(e.value)};
    int byAvgDesc(String a, String b) {
      final c = stats[b]!.average.compareTo(stats[a]!.average);
      return c != 0 ? c : stats[b]!.count.compareTo(stats[a]!.count); // more reviews wins a tie
    }

    final best = stats.keys.toList()..sort(byAvgDesc);
    final worst = stats.keys.toList()
      ..sort((a, b) {
        final c = stats[a]!.average.compareTo(stats[b]!.average);
        return c != 0 ? c : stats[b]!.count.compareTo(stats[a]!.count);
      });
    final bestTop = best.take(5).toList();
    // don't repeat products already in the best list when there are only a few
    final worstTop = worst.where((id) => !bestTop.contains(id) || stats.length > 10).take(5).toList();

    Widget list(List<String> ids, {required bool good}) => ids.isEmpty
        ? Text(good ? 'No reviews yet.' : 'Not enough reviewed products yet.', style: TextStyle(color: AppColors.muted))
        : Column(children: [
            for (final (rank, id) in ids.indexed)
              _ProductRow(
                rank: rank + 1,
                product: products[id],
                fallbackName: 'Deleted product',
                productId: id,
                trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star_rounded, size: 16, color: Color(0xFFFFB400)),
                    const SizedBox(width: 3),
                    Text(stats[id]!.average.toStringAsFixed(1),
                        style: TextStyle(fontWeight: FontWeight.w800, color: good ? AppColors.ink : AppColors.dangerText)),
                  ]),
                  Text('${stats[id]!.count} review${stats[id]!.count == 1 ? '' : 's'}',
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ]),
              ),
          ]);

    if (error) {
      return _ChartCard(title: 'Ratings', child: Text('Could not load reviews.', style: TextStyle(color: AppColors.dangerText)));
    }
    final bestCard = _ChartCard(title: 'Best rated', subtitle: 'All-time customer reviews', child: list(bestTop, good: true));
    final worstCard = _ChartCard(title: 'Worst rated', subtitle: 'Check these products', child: list(worstTop, good: false));

    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 760
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: bestCard),
              const SizedBox(width: 16),
              Expanded(child: worstCard),
            ])
          : Column(children: [bestCard, const SizedBox(height: 16), worstCard]),
    );
  }
}

// ---------------------------------------------------------------- shared row

class _ProductRow extends StatelessWidget {
  final int rank;
  final Product? product;
  final String fallbackName;
  final String productId;
  final Widget trailing;
  final double? bar; // 0..1 relative bar under the name
  const _ProductRow({
    required this.rank,
    required this.product,
    required this.fallbackName,
    required this.productId,
    required this.trailing,
    this.bar,
  });

  @override
  Widget build(BuildContext context) {
    final p = product;
    final image = (p != null && p.images.isNotEmpty) ? p.images.first : null;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: p == null ? null : () => context.push('/product/$productId'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          SizedBox(
            width: 22,
            child: Text('$rank', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.faint)),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 42,
              height: 42,
              child: image == null
                  ? Container(color: AppColors.surfaceTint, child: Icon(Icons.image_outlined, color: AppColors.faint))
                  : CachedNetworkImage(imageUrl: CloudinaryService.thumb(image, width: 120), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p?.name ?? fallbackName,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (bar != null) ...[
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: bar,
                    minHeight: 6,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation(AppColors.pink),
                  ),
                ),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          trailing,
        ]),
      ),
    );
  }
}
