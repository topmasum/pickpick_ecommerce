import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../models/category.dart';
import '../../services/category_service.dart';
import '../../services/cloudinary_services.dart';
import '../../services/product_service.dart';
import '../../widgets/image_picker_grid.dart';
import '../../widgets/ui_kit.dart';
import 'admin_shell.dart';

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  final _service = CategoryService();
  final _stream = CategoryService().watchAll();

  Future<void> _edit({Category? existing, required int nextOrder}) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final order = TextEditingController(text: '${existing?.sortOrder ?? nextOrder}');
    final formKey = GlobalKey<FormState>();
    var image = existing?.image ?? '';
    var uploading = false;
    bool? showAll = existing?.showAllSizes; // null = decide from the name

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
        scrollable: true, // small screens: scroll instead of "bottom overflowed"
        title: Text(existing == null ? 'New category' : 'Edit category'),
        content: SizedBox(
          width: Screen.dialogWidth(context, max: 380),
          child: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Picture (square works best)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ImagePickerGrid(
              images: image.isEmpty ? const [] : [image],
              maxImages: 1,
              onChanged: (urls) => setD(() => image = urls.isEmpty ? '' : urls.first),
              onUploadingChanged: (u) => setD(() => uploading = u),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: name,
              autofocus: true,
              onChanged: (_) => setD(() {}), // updates the size switch default while typing
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name (e.g. Shoes)'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: order,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Display order', helperText: 'Lower shows first'),
            ),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Show sold-out sizes crossed out', style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text('ON for shoes (customer sees every size).\nOFF for clothing (only sizes in stock).',
                      style: TextStyle(fontSize: 12.5)),
                ]),
              ),
              const SizedBox(width: 8),
              Switch(
                value: showAll ?? Category.guessShowAllSizes(name.text),
                onChanged: (v) => setD(() => showAll = v),
              ),
            ]),
          ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 40)),
            onPressed: uploading
                ? null
                : () {
                    if (formKey.currentState!.validate()) Navigator.pop(c, true);
                  },
            child: Text(uploading ? 'Uploading…' : 'Save'),
          ),
        ],
      ),
      ),
    );

    if (saved == true) {
      final cat = Category(
        id: existing?.id ?? '',
        name: name.text.trim(),
        image: image,
        sortOrder: int.tryParse(order.text) ?? nextOrder,
        showAllSizes: showAll ?? Category.guessShowAllSizes(name.text),
      );
      if (existing == null) {
        await _service.create(cat);
      } else {
        await _service.update(cat);
      }
    }
    // Controllers are not disposed here on purpose: the dialog's closing
    // animation may still use them. They are tiny and get garbage-collected.
  }

  Future<void> _delete(Category c) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await ProductService().categoryHasProducts(c.id)) {
      messenger.showSnackBar(SnackBar(
        content: Text('"${c.name}" still has products. Move or delete them first.'),
      ));
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text('Delete "${c.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await _service.delete(c.id);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Category>>(
      stream: _stream,
      builder: (context, snap) {
        final cats = snap.data ?? const <Category>[];
        final nextOrder = cats.isEmpty ? 1 : cats.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(nextOrder: nextOrder),
            icon: const Icon(Icons.add),
            label: const Text('Add category'),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(title: 'Categories'),
              Expanded(
                child: snap.hasError
                    ? Center(child: Text('Error: ${snap.error}'))
                    : !snap.hasData
                        ? const Center(child: CircularProgressIndicator())
                        : cats.isEmpty
                            ? const Center(
                                child: Text('No categories yet.\nAdd e.g. Clothing, Shoes, Belts, Caps.',
                                    textAlign: TextAlign.center))
                            : ListView(
                                padding: EdgeInsets.fromLTRB(Screen.isPhone(context) ? 14 : 20, 0, Screen.isPhone(context) ? 14 : 20, 100),
                                children: [
                                  for (final c in cats)
                                    Card(
                                      color: AppColors.surface,
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          radius: 24,
                                          backgroundColor: AppColors.surfaceTint,
                                          backgroundImage: c.image.isEmpty
                                              ? null
                                              : CachedNetworkImageProvider(CloudinaryService.thumb(c.image, width: 150)),
                                          child: c.image.isEmpty
                                              ? Text('${c.sortOrder}',
                                                  style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink))
                                              : null,
                                        ),
                                        subtitle: Text(
                                            'Order ${c.sortOrder} · ${c.showAllSizes ? 'All sizes shown' : 'In-stock sizes only'}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis),
                                        title: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                        onTap: () => _edit(existing: c, nextOrder: nextOrder),
                                        trailing: IconButton(
                                          tooltip: 'Delete',
                                          icon: const Icon(Icons.delete_outline),
                                          onPressed: () => _delete(c),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
              ),
            ],
          ),
        );
      },
    );
  }
}
