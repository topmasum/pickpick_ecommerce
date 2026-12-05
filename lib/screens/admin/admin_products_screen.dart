import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/category_service.dart';
import '../../services/cloudinary_services.dart';
import '../../services/product_service.dart';
import 'admin_shell.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final _products = ProductService();
  final _productStream = ProductService().watchAll();
  final _categoryStream = CategoryService().watchAll();
  String _search = '';

  Future<void> _delete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('"${p.name}" will be removed permanently. Old orders keep their copy of the item.\n\n'
            'Tip: turn it OFF instead if you might sell it again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await _products.delete(p.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/admin/products/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminPageHeader(title: 'Products'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search products'),
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Category>>(
              stream: _categoryStream,
              builder: (context, catSnap) {
                final catNames = {for (final c in catSnap.data ?? const <Category>[]) c.id: c.name};
                return StreamBuilder<List<Product>>(
                  stream: _productStream,
                  builder: (context, snap) {
                    if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                    final list = snap.data!
                        .where((p) => _search.isEmpty || p.name.toLowerCase().contains(_search))
                        .toList();
                    if (list.isEmpty) {
                      return const Center(child: Text('No products yet. Tap "Add product".'));
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final p = list[i];
                        final prices = p.variants.map(p.priceOf).toList()..sort();
                        final priceText = prices.isEmpty
                            ? taka(p.basePrice)
                            : prices.first == prices.last
                                ? taka(prices.first)
                                : '${taka(prices.first)} – ${taka(prices.last)}';
                        final thumb = ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: p.images.isEmpty
                                ? const Icon(Icons.image_not_supported_outlined)
                                : CachedNetworkImage(
                                    imageUrl: CloudinaryService.thumb(p.images.first, width: 150),
                                    fit: BoxFit.cover,
                                  ),
                          ),
                        );
                        final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(
                            '${catNames[p.categoryId] ?? 'No category'} · $priceText\n'
                            'Stock ${p.totalStock} · ${p.variants.length} variant(s)',
                            style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                          ),
                        ]);
                        final phone = MediaQuery.sizeOf(context).width < 600;
                        // phones: smaller icons + switch so the controls take less room
                        final iconSize = phone ? 20.0 : 24.0;
                        final density = phone ? VisualDensity.compact : VisualDensity.standard;
                        final actions = Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            visualDensity: density,
                            iconSize: iconSize,
                            tooltip: p.isNewArrival ? 'Pinned to New arrivals (tap to unpin)' : 'Pin to New arrivals',
                            icon: Icon(
                              p.isNewArrival ? Icons.auto_awesome_rounded : Icons.auto_awesome_outlined,
                              color: p.isNewArrival ? const Color(0xFFEE348E) : Colors.grey,
                            ),
                            onPressed: () => _products.setNewArrival(p.id, !p.isNewArrival),
                          ),
                          Tooltip(
                            message: p.isActive ? 'Visible in shop' : 'Hidden from shop',
                            child: Transform.scale(
                              scale: phone ? 0.75 : 1,
                              child: Switch(
                                value: p.isActive,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                onChanged: (v) => _products.setActive(p.id, v),
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: density,
                            iconSize: iconSize,
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(p),
                          ),
                        ]);
                        return Card(
                          color: AppColors.surface,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => context.go('/admin/products/${p.id}/edit'),
                            child: Padding(
                              padding: EdgeInsets.all(phone ? 10 : 12),
                              child: phone
                                  // phone: actions on their own line under the product
                                  ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                      Row(children: [thumb, const SizedBox(width: 12), Expanded(child: info)]),
                                      const SizedBox(height: 2),
                                      Row(children: [
                                        // small status text so the switch is understandable
                                        Expanded(
                                          child: Text(p.isActive ? 'Visible in shop' : 'Hidden from shop',
                                              style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: p.isActive ? AppColors.muted : AppColors.dangerText)),
                                        ),
                                        actions,
                                      ]),
                                    ])
                                  : Row(children: [thumb, const SizedBox(width: 14), Expanded(child: info), actions]),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
