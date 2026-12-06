import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../models/promo_banner.dart';
import '../../providers/history_provider.dart';
import '../../services/banner_service.dart';
import '../../services/category_service.dart';
import '../../services/product_service.dart';
import '../../widgets/arrow_scroll_row.dart';
import '../../widgets/end_of_list.dart';
import '../../widgets/banner_slider.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/product_card.dart';
import '../../widgets/shop_app_bar.dart';
import '../../widgets/ui_kit.dart';

/// Home page (sections) and category page (grid) in one screen.
///  - "/"              -> gradient header, banner slider, category circles,
///                        New arrivals (max 5), Just for you (recently viewed + suggestions), one row per category
///  - "/category/:id"  -> same header, category circles, grid for that category
///  - typing a search  -> grid of results
class HomeScreen extends StatefulWidget {
  final String? initialCategoryId;
  const HomeScreen({super.key, this.initialCategoryId});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// categoryId -> show all sizes (shoes) or only in-stock sizes (clothing)
  Map<String, bool> _showAll = const {};

  // One query each, filtered on the device: fewer Firestore indexes, instant switching.
  final _productStream = ProductService().watchActive();
  final _categoryStream = CategoryService().watchAll();
  final _scroll = ScrollController(); // for "Back to top" in the end-of-list footer
  final _bannerStream = BannerService().watchActive();
  final _searchCtrl = TextEditingController();
  String _search = '';
  Timer? _searchSave; // remembers a search after the customer stops typing

  String? get _categoryId => widget.initialCategoryId;

  @override
  void dispose() {
    _searchSave?.cancel();
    _searchCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _openCategory(String? id) {
    _searchCtrl.clear();
    setState(() => _search = '');
    if (id == _categoryId) return;
    if (id == null) {
      // "All": back to the home page
      context.canPop() ? context.pop() : context.go('/');
    } else if (_categoryId == null) {
      context.push('/category/$id'); // home -> category: back returns home
    } else {
      context.replace('/category/$id'); // category -> other category: back still returns home
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryProvider>(); // rebuilds when views/searches change
    return Scaffold(
      body: StreamBuilder<List<Category>>(
        stream: _categoryStream,
        builder: (context, catSnap) {
          final cats = catSnap.data ?? const <Category>[];
          _showAll = {for (final c in cats) c.id: c.showAllSizes};
          return StreamBuilder<List<Product>>(
            stream: _productStream,
            builder: (context, prodSnap) {
              final products = _sorted(prodSnap.data ?? const <Product>[]);
              return CustomScrollView(
                controller: _scroll,
                slivers: [
                  _header(),
                  ..._body(cats, products, prodSnap, history),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// In-stock first, then newest
  List<Product> _sorted(List<Product> list) => [...list]
    ..sort((a, b) {
      final sa = a.totalStock > 0 ? 0 : 1;
      final sb = b.totalStock > 0 ? 0 : 1;
      if (sa != sb) return sa - sb;
      return (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000));
    });

  // ---------------------------------------------------------------- sizes
  /// 0 = small phone (< 380 px), 1 = phone (< 600 px), 2 = tablet / web
  int get _sizeClass {
    final w = MediaQuery.sizeOf(context).width;
    return w < 380 ? 0 : (w < 600 ? 1 : 2);
  }

  T _pick<T>(T small, T phone, T wide) => [small, phone, wide][_sizeClass];

  // ---------------------------------------------------------------- header
  Widget _header() {
    final toolbar = _pick(52.0, 58.0, 64.0);
    final field = _pick(40.0, 44.0, 54.0); // height of the search box itself
    final searchBar = field + _pick(10.0, 12.0, 16.0); // + space under it
    final logo = _pick(34.0, 40.0, 44.0);
    // banner slider shows 92% of the width -> 4% gap each side; search bar lines up with it
    final wideSide = MediaQuery.sizeOf(context).width * 0.04;
    return SliverAppBar(
      pinned: true,
      expandedHeight: toolbar + searchBar + _pick(6.0, 10.0, 16.0),
      toolbarHeight: toolbar,
      backgroundColor: AppColors.purple,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: _categoryId != null ? const ShopBackButton() : null,
      titleSpacing: _categoryId != null ? 0 : 16,
      title: InkWell(
        onTap: () => _openCategory(null),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: logo,
            height: logo,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            // logo art sits within ~77% of the image from the center, so a circle doesn't cut it;
            // zoom a little so it fills the circle
            child: Transform.scale(
              scale: 1.12,
              child: Image.asset('assets/images/pickpick.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.shopping_bag, color: AppColors.pink)),
            ),
          ),
          SizedBox(width: _pick(8.0, 10.0, 10.0)),
          Text(AppInfo.name,
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w900, fontSize: _pick(18.0, 20.0, 22.0), letterSpacing: 0.3)),
        ]),
      ),
      actions: const [CartIconButton(), AccountIconButton(), SizedBox(width: 8)],
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: AppGradients.brand,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
      ),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(searchBar),
        child: Center(
          child: ConstrainedBox(
            // phones: narrower bar with side space; tablet / web: as wide as the banner below
            constraints: BoxConstraints(maxWidth: _sizeClass < 2 ? 620 : double.infinity),
            child: Padding(
              padding: EdgeInsets.fromLTRB(_pick(26.0, 32.0, wideSide), 0, _pick(26.0, 32.0, wideSide), _pick(10.0, 12.0, 16.0)),
              child: Container(
                height: field,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(_pick(12.0, 14.0, 18.0)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) {
                    setState(() => _search = v.trim().toLowerCase());
                    _searchSave?.cancel();
                    _searchSave = Timer(const Duration(milliseconds: 1200), () {
                      if (mounted && _search.length >= 2) context.read<HistoryProvider>().addSearch(_search);
                    });
                  },
                  onSubmitted: (v) => context.read<HistoryProvider>().addSearch(v),
                  style: TextStyle(fontSize: _pick(13.0, 14.0, 15.0)),
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    prefixIconConstraints: BoxConstraints(minWidth: field, minHeight: field),
                    suffixIconConstraints: BoxConstraints(minWidth: field, minHeight: field),
                    hintStyle: TextStyle(fontSize: _pick(13.0, 14.0, 15.0), color: AppColors.faint),
                    hintText: 'Search clothes, shoes, belts, caps…',
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.pink, size: _pick(20.0, 22.0, 24.0)),
                    suffixIcon: _search.isEmpty
                        ? null
                        : IconButton(
                            iconSize: _pick(18.0, 20.0, 22.0),
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _search = '');
                            },
                          ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    fillColor: Colors.transparent,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- body
  List<Widget> _body(
      List<Category> cats, List<Product> products, AsyncSnapshot<List<Product>> snap, HistoryProvider history) {
    if (snap.hasError) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(icon: Icons.wifi_off_rounded, title: 'Could not load products', message: '${snap.error}'),
        ),
      ];
    }
    if (!snap.hasData) {
      return [const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))];
    }

    // Search results
    if (_search.isNotEmpty) {
      final results = products.where((p) => p.name.toLowerCase().contains(_search)).toList();
      return [
        SliverToBoxAdapter(child: SectionHeader(title: '${results.length} result(s) for "$_search"')),
        ..._grid(results, emptyText: 'Nothing matches your search.'),
      ];
    }

    final categoryRow = SliverToBoxAdapter(child: _categoryRow(cats));

    // Category page
    if (_categoryId != null) {
      final cat = cats.where((c) => c.id == _categoryId).firstOrNull;
      final list = products.where((p) => p.categoryId == _categoryId).toList();
      return [
        categoryRow,
        SliverToBoxAdapter(child: SectionHeader(title: cat?.name ?? 'Products')),
        ..._grid(list, emptyText: 'No products in this category yet.'),
      ];
    }

    // Home sections
    if (products.isEmpty) {
      return [
        categoryRow,
        const SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(icon: Icons.storefront_rounded, title: 'New collection coming soon'),
        ),
      ];
    }
    final newest = [...products]..sort((a, b) => (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));
    // New arrivals: products the admin pinned first, then the newest ones. Max 5.
    final inStockNewest = newest.where((p) => p.totalStock > 0).toList();
    final newArrivals = [
      ...inStockNewest.where((p) => p.isNewArrival),
      ...inStockNewest.where((p) => !p.isNewArrival),
    ].take(5).toList();

    final forYou = _justForYou(products, history);

    return [
      SliverToBoxAdapter(
        child: StreamBuilder<List<PromoBanner>>(
          stream: _bannerStream,
          builder: (_, s) {
            final banners = s.data ?? const <PromoBanner>[];
            if (banners.isEmpty) return const SizedBox(height: 4);
            return Padding(padding: const EdgeInsets.only(top: 18), child: BannerSlider(banners: banners));
          },
        ),
      ),
      categoryRow,
      if (newArrivals.isNotEmpty) ...[
        SliverToBoxAdapter(child: _centered(SectionHeader(title: 'New arrivals ✨'))),
        SliverToBoxAdapter(child: _productRow(newArrivals, badgeFor: (_) => 'NEW')),
      ],
      if (forYou.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: _centered(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionHeader(
              title: 'Just for you 💜',
              action: 'Clear',
              onAction: () => context.read<HistoryProvider>().clear(),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(31, 0, 16, 6),
              child: Text('Recently viewed + picks based on your searches',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ),
          ])),
        ),
        SliverToBoxAdapter(child: _productRow(forYou.map((e) => e.product).toList(), badgeFor: (i) => forYou[i].badge)),
      ],
      for (final c in cats)
        if (products.any((p) => p.categoryId == c.id)) ...[
          SliverToBoxAdapter(
            child: _centered(SectionHeader(title: c.name, action: 'See all', onAction: () => _openCategory(c.id))),
          ),
          SliverToBoxAdapter(child: _productRow(products.where((p) => p.categoryId == c.id).take(10).toList())),
        ],
    ];
  }

  /// Recently viewed products (newest first) + up to 2 suggestions that match
  /// the customer's recent searches or the categories they've been looking at.
  List<({Product product, String badge})> _justForYou(List<Product> products, HistoryProvider history) {
    final byId = {for (final p in products) p.id: p};
    final viewed = [for (final id in history.viewed) if (byId[id] != null) byId[id]!];
    if (viewed.isEmpty && history.searches.isEmpty) return const [];

    final viewedIds = viewed.map((p) => p.id).toSet();
    final viewedCats = viewed.map((p) => p.categoryId).toList();
    int score(Product p) {
      final name = '${p.name} ${p.description}'.toLowerCase();
      var s = 0;
      for (final term in history.searches) {
        if (term.split(' ').every(name.contains)) s += 3;
      }
      s += viewedCats.where((c) => c == p.categoryId).length.clamp(0, 2);
      return s;
    }

    final candidates = products.where((p) => !viewedIds.contains(p.id) && p.totalStock > 0).toList()
      ..sort((a, b) {
        final d = score(b).compareTo(score(a));
        return d != 0 ? d : (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000));
      });
    final suggested = candidates.where((p) => score(p) > 0).take(2).toList();

    return [
      for (final p in viewed) (product: p, badge: 'Viewed'),
      for (final p in suggested) (product: p, badge: 'For you'),
    ];
  }

  Widget _centered(Widget child) => Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1232), child: child),
      );

  Widget _categoryRow(List<Category> cats) {
    if (cats.isEmpty) return const SizedBox(height: 8);
    final tileSize = _pick(54.0, 62.0, 72.0); // smaller circles on phones
    return _centered(Padding(
      padding: EdgeInsets.only(top: _pick(12.0, 14.0, 18.0)),
      child: SizedBox(
        height: _pick(88.0, 98.0, 112.0),
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: _pick(8.0, 10.0, 12.0)),
          children: [
            FadeSlideIn(
              from: const Offset(0.2, 0),
              child: CategoryTile(
                category: null,
                size: tileSize,
                selected: _categoryId == null,
                onTap: () => _openCategory(null),
              ),
            ),
            for (var i = 0; i < cats.length; i++)
              FadeSlideIn(
                delay: FadeSlideIn.stagger(i + 1),
                from: const Offset(0.2, 0),
                child: CategoryTile(
                  category: cats[i],
                  size: tileSize,
                  selected: _categoryId == cats[i].id,
                  onTap: () => _openCategory(cats[i].id),
                ),
              ),
          ],
        ),
      ),
    ));
  }

  /// Horizontal scrolling row of product cards
  Widget _productRow(List<Product> list, {String? Function(int i)? badgeFor}) {
    if (list.isEmpty) return const SizedBox.shrink();
    return _centered(ArrowScrollRow(
      height: 312,
      arrowTop: 0,
      itemCount: list.length,
      itemBuilder: (_, i) => FadeSlideIn(
          delay: FadeSlideIn.stagger(i),
          from: const Offset(0.15, 0),
          child: SizedBox(
            width: 180,
            child: ProductCard(
              product: list[i],
              showAllSizes: _showAll[list[i].categoryId] ?? false,
              badge: badgeFor?.call(i),
            ),
          ),
        ),
    ));
  }

  List<Widget> _grid(List<Product> list, {String emptyText = 'No products found.'}) {
    if (list.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 40),
            child: EmptyState(icon: Icons.search_off_rounded, title: emptyText),
          ),
        ),
      ];
    }
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 1232 ? (width - 1200) / 2 : 16.0;
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(side, 4, side, 0),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisSpacing: 16,
            crossAxisSpacing: 14,
            childAspectRatio: 0.58,
          ),
          delegate: SliverChildBuilderDelegate(
            (_, i) => FadeSlideIn(
              delay: FadeSlideIn.stagger(i),
              child: ProductCard(product: list[i], showAllSizes: _showAll[list[i].categoryId] ?? false),
            ),
            childCount: list.length,
          ),
        ),
      ),
      // end-of-list animation: only on category pages and search results, not the home page
      SliverToBoxAdapter(
        child: EndOfListFooter(
          onBackToTop: () =>
              _scroll.animateTo(0, duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic),
        ),
      ),
    ];
  }
}
