import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/category_service.dart';
import '../../services/product_service.dart';
import '../../widgets/image_picker_grid.dart';
import 'admin_shell.dart';

/// Add product (productId == null) or edit product.
class ProductFormScreen extends StatefulWidget {
  final String? productId;
  const ProductFormScreen({super.key, this.productId});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

String _newVariantId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

/// Editable row for one variant (size + color + stock ...)
class _VariantDraft {
  final String id; // kept forever so carts/orders keep pointing to the same variant
  final TextEditingController size;
  final TextEditingController color;
  final TextEditingController price;
  final TextEditingController stock;
  final TextEditingController sku;

  _VariantDraft({String? id, String size = '', String color = '', String price = '', String stock = '', String sku = ''})
      : id = id ?? _newVariantId(),
        size = TextEditingController(text: size),
        color = TextEditingController(text: color),
        price = TextEditingController(text: price),
        stock = TextEditingController(text: stock),
        sku = TextEditingController(text: sku);

  factory _VariantDraft.fromVariant(Variant v) => _VariantDraft(
    id: v.id,
    size: v.size,
    color: v.color,
    price: v.price == null ? '' : _num(v.price!),
    stock: '${v.stock}',
    sku: v.sku,
  );

  Variant toVariant() => Variant(
    id: id,
    size: size.text.trim(),
    color: color.text.trim(),
    price: price.text.trim().isEmpty ? null : double.parse(price.text.trim()),
    stock: int.parse(stock.text.trim()),
    sku: sku.text.trim(),
  );

  void dispose() {
    for (final c in [size, color, price, stock, sku]) {
      c.dispose();
    }
  }
}

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  final _products = ProductService();
  final _categoryStream = CategoryService().watchAll();

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _basePrice = TextEditingController();
  String? _categoryId;
  bool _isActive = true;
  List<String> _images = [];
  final List<_VariantDraft> _variants = [];
  DateTime? _createdAt;

  bool _loading = false;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _load();
    } else {
      _variants.add(_VariantDraft());
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final p = await _products.getById(widget.productId!);
    if (!mounted) return;
    if (p == null) {
      setState(() {
        _loading = false;
        _error = 'Product not found.';
      });
      return;
    }
    setState(() {
      _name.text = p.name;
      _description.text = p.description;
      _basePrice.text = _num(p.basePrice);
      _categoryId = p.categoryId.isEmpty ? null : p.categoryId;
      _isActive = p.isActive;
      _images = List.of(p.images);
      _createdAt = p.createdAt;
      _variants
        ..clear()
        ..addAll(p.variants.map(_VariantDraft.fromVariant));
      if (_variants.isEmpty) _variants.add(_VariantDraft());
      _loading = false;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _basePrice.dispose();
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  void _addVariant() => setState(() => _variants.add(_VariantDraft()));

  void _removeVariant(int i) {
    if (_variants.length == 1) return;
    setState(() => _variants.removeAt(i).dispose());
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (_categoryId == null) {
      setState(() => _error = 'Choose a category.');
      return;
    }
    if (_images.isEmpty) {
      setState(() => _error = 'Add at least one photo.');
      return;
    }
    final variants = _variants.map((v) => v.toVariant()).toList();
    final keys = variants.map((v) => '${v.size.toLowerCase()}|${v.color.toLowerCase()}').toList();
    if (keys.toSet().length != keys.length) {
      setState(() => _error = 'Two variants have the same size and color.');
      return;
    }

    final product = Product(
      id: widget.productId ?? '',
      name: _name.text.trim(),
      description: _description.text.trim(),
      categoryId: _categoryId!,
      basePrice: double.parse(_basePrice.text.trim()),
      images: _images,
      variants: variants,
      isActive: _isActive,
      createdAt: _createdAt,
    );

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _products.update(product);
      } else {
        await _products.create(product);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Product updated' : 'Product added')),
      );
      context.go('/admin/products');
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---------- validators ----------
  static String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  static String? _price(String? v, {bool optional = false}) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return optional ? null : 'Required';
    final n = double.tryParse(t);
    if (n == null || n <= 0) return 'Invalid price';
    return null;
  }

  static String? _stock(String? v) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null || n < 0) return '0 or more';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final numberOnly = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            AdminPageHeader(
              title: _isEdit ? 'Edit product' : 'Add product',
              actions: [
                TextButton(onPressed: () => context.go('/admin/products'), child: const Text('Cancel')),
              ],
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Section(
                        title: 'Photos',
                        subtitle: 'First photo is the cover. Up to 8.',
                        child: ImagePickerGrid(
                          images: _images,
                          onChanged: (urls) => setState(() => _images = urls),
                          onUploadingChanged: (u) => setState(() => _uploading = u),
                        ),
                      ),
                      _Section(
                        title: 'Details',
                        child: Column(children: [
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(labelText: 'Product name *'),
                            validator: _required,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _description,
                            minLines: 3,
                            maxLines: 8,
                            decoration: const InputDecoration(
                                labelText: 'Description', alignLabelWithHint: true),
                          ),
                          const SizedBox(height: 14),
                          StreamBuilder<List<Category>>(
                            stream: _categoryStream,
                            builder: (context, snap) {
                              final cats = snap.data ?? const <Category>[];
                              if (snap.hasData && cats.isEmpty) {
                                return Row(children: [
                                  const Expanded(child: Text('No categories yet.')),
                                  TextButton(
                                    onPressed: () => context.go('/admin/categories'),
                                    child: const Text('Create categories first'),
                                  ),
                                ]);
                              }
                              final valid = cats.any((c) => c.id == _categoryId) ? _categoryId : null;
                              return DropdownButtonFormField<String>(
                                key: ValueKey('cat-${cats.length}-$valid'),
                                initialValue: valid,
                                decoration: const InputDecoration(labelText: 'Category *'),
                                items: [
                                  for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name)),
                                ],
                                onChanged: (v) => setState(() => _categoryId = v),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _basePrice,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: numberOnly,
                            decoration: const InputDecoration(
                              labelText: 'Price (৳) *',
                              helperText: 'Used for every variant unless the variant has its own price',
                            ),
                            validator: (v) => _price(v),
                          ),
                          const SizedBox(height: 6),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Visible in shop'),
                            subtitle: const Text('Turn off to hide without deleting'),
                            value: _isActive,
                            onChanged: (v) => setState(() => _isActive = v),
                          ),
                        ]),
                      ),
                      _Section(
                        title: 'Variants & stock',
                        subtitle: 'One row per size/color. For one-size items (belts, caps) use size "Free".',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < _variants.length; i++)
                              _VariantRow(
                                key: ObjectKey(_variants[i]),
                                draft: _variants[i],
                                index: i,
                                canRemove: _variants.length > 1,
                                onRemove: () => _removeVariant(i),
                                numberOnly: numberOnly,
                                digitsOnly: digitsOnly,
                                requiredV: _required,
                                priceV: (v) => _price(v, optional: true),
                                stockV: _stock,
                              ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _addVariant,
                                icon: const Icon(Icons.add),
                                label: const Text('Add variant'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ),
                      FilledButton(
                        onPressed: (_saving || _uploading) ? null : _save,
                        child: _saving
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(_uploading ? 'Uploading photos…' : (_isEdit ? 'Save changes' : 'Add product')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  const _Section({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    ),
  );
}

class _VariantRow extends StatelessWidget {
  final _VariantDraft draft;
  final int index;
  final bool canRemove;
  final VoidCallback onRemove;
  final List<TextInputFormatter> numberOnly;
  final List<TextInputFormatter> digitsOnly;
  final FormFieldValidator<String> requiredV;
  final FormFieldValidator<String> priceV;
  final FormFieldValidator<String> stockV;

  const _VariantRow({
    super.key,
    required this.draft,
    required this.index,
    required this.canRemove,
    required this.onRemove,
    required this.numberOnly,
    required this.digitsOnly,
    required this.requiredV,
    required this.priceV,
    required this.stockV,
  });

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, String label,
        {FormFieldValidator<String>? validator, List<TextInputFormatter>? formatters, TextInputType? keyboard}) =>
        SizedBox(
          width: 150,
          child: TextFormField(
            controller: c,
            keyboardType: keyboard,
            inputFormatters: formatters,
            decoration: InputDecoration(labelText: label, isDense: true),
            validator: validator,
          ),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                field(draft.size, 'Size *', validator: requiredV),
                field(draft.color, 'Color *', validator: requiredV),
                field(draft.stock, 'Stock *',
                    validator: stockV, formatters: digitsOnly, keyboard: TextInputType.number),
                field(draft.price, 'Own price (৳)',
                    validator: priceV,
                    formatters: numberOnly,
                    keyboard: const TextInputType.numberWithOptions(decimal: true)),
                field(draft.sku, 'SKU / code'),
              ],
            ),
          ),
          IconButton(
            tooltip: canRemove ? 'Remove variant' : 'At least one variant is needed',
            onPressed: canRemove ? onRemove : null,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}