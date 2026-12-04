import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/category.dart';
import '../../services/category_service.dart';
import '../../services/product_service.dart';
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

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(existing == null ? 'New category' : 'Edit category'),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: name,
              autofocus: true,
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
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 40)),
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(c, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final cat = Category(
        id: existing?.id ?? '',
        name: name.text.trim(),
        image: existing?.image ?? '',
        sortOrder: int.tryParse(order.text) ?? nextOrder,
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
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  children: [
                    for (final c in cats)
                      Card(
                        color: Colors.white,
                        child: ListTile(
                          leading: CircleAvatar(child: Text('${c.sortOrder}')),
                          title: Text(c.name),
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