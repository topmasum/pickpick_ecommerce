import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../services/category_service.dart';
import '../../services/product_service.dart';
import '../../widgets/image_picker_grid.dart';
import '../../widgets/ui_kit.dart';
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

/// Which ready-made size list the quick-add panel offers
enum _SizeKind { clothing, shoes, oneSize }

const _presets = {
  _SizeKind.clothing: ['XS', 'S', 'M', 'L', 'XL', 'XXL', '3XL'],
  _SizeKind.shoes: ['36', '37', '38', '39', '40', '41', '42', '43', '44', '45', '46'],
  _SizeKind.oneSize: ['Free'],
};

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  final _products = ProductService();
  final _categoryStream = CategoryService().watchAll();

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _basePrice = TextEditingController();
  String? _categoryId;
  bool _isActive = true;
  bool _isNewArrival = false;
  List<String> _images = [];
  final List<_VariantDraft> _variants = [];
  DateTime? _createdAt;

  // ----- quick add -----
  List<Category> _cats = const [];
  _SizeKind? _kindOverride; // null = decide from the category
  final Set<String> _qaSizes = {};
  final _qaColor = TextEditingController();
  final _qaStock = TextEditingController(text: '5');

  bool _loading = false;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  bool get _isEdit => widget.productId != null;

  StreamSubscription<List<Category>>? _catSub;

  @override
  void initState() {
    super.initState();
    // Keep a copy of the categories so Quick add knows clothing vs shoes
    _catSub = CategoryService().watchAll().listen((c) {
      if (mounted) setState(() => _cats = c);
    }, onError: (_) {});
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
      _isNewArrival = p.isNewArrival;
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
    _catSub?.cancel();
    _qaColor.dispose();
    _qaStock.dispose();
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  void _addVariant() => setState(() => _variants.add(_VariantDraft()));

  /// Clothing / shoes / one size, guessed from the chosen category unless the admin switched it
  _SizeKind get _kind {
    if (_kindOverride != null) return _kindOverride!;
    final cat = _cats.where((c) => c.id == _categoryId).firstOrNull;
    if (cat == null) return _SizeKind.clothing;
    final n = cat.name.toLowerCase();
    if (n.contains('belt') || n.contains('cap') || n.contains('hat') || n.contains('accessor')) {
      return _SizeKind.oneSize;
    }
    return cat.showAllSizes ? _SizeKind.shoes : _SizeKind.clothing;
  }

  bool _isBlank(_VariantDraft d) =>
      d.size.text.trim().isEmpty && d.color.text.trim().isEmpty && d.stock.text.trim().isEmpty;

  /// Adds one variant row per selected size, all with the same color + stock.
  void _quickAdd() {
    final color = _qaColor.text.trim();
    final stock = int.tryParse(_qaStock.text.trim());
    final sizes = _kind == _SizeKind.oneSize
        ? ['Free']
        : _presets[_kind]!.where(_qaSizes.contains).toList();
    final messenger = ScaffoldMessenger.of(context);

    if (sizes.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Tap the sizes you want to add first.')));
      return;
    }
    if (color.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Type a color (e.g. Black).')));
      return;
    }
    if (stock == null || stock < 0) {
      messenger.showSnackBar(const SnackBar(content: Text('Enter stock per size (0 or more).')));
      return;
    }

    var added = 0;
    var skipped = 0;
    setState(() {
      // drop the empty starter row(s) so the list stays clean
      final blanks = _variants.where(_isBlank).toList();
      for (final b in blanks) {
        _variants.remove(b);
        b.dispose();
      }
      for (final size in sizes) {
        final exists = _variants.any((v) =>
            v.size.text.trim().toLowerCase() == size.toLowerCase() &&
            v.color.text.trim().toLowerCase() == color.toLowerCase());
        if (exists) {
          skipped++;
          continue;
        }
        _variants.add(_VariantDraft(size: size, color: color, stock: '$stock'));
        added++;
      }
      if (_variants.isEmpty) _variants.add(_VariantDraft());
      _qaSizes.clear();
      _qaColor.clear();
    });
    messenger.showSnackBar(SnackBar(
      content: Text('Added $added variant(s) in $color${skipped > 0 ? ' · $skipped already existed' : ''}. '
          'Add another color the same way.'),
    ));
  }

  Widget _quickAddPanel() {
    final kind = _kind;
    final sizes = _presets[kind]!;
    final allSelected = sizes.every(_qaSizes.contains);
    final phone = Screen.isPhone(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(phone ? 12 : 16),
      decoration: BoxDecoration(gradient: AppGradients.soft, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.bolt_rounded, color: AppColors.pink),
          const SizedBox(width: 6),
          Text('Quick add sizes', style: TextStyle(fontWeight: FontWeight.w900, fontSize: phone ? 15 : 16)),
        ]),
        const SizedBox(height: 4),
        Text('Pick sizes, type one color and stock, tap Add. Repeat for each color.',
            style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
        const SizedBox(height: 12),
        // phones: small chips that wrap (the segmented bar broke "Clothing" into 2 lines)
        if (phone)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (k, label) in [
              (_SizeKind.clothing, 'Clothing'),
              (_SizeKind.shoes, 'Shoes'),
              (_SizeKind.oneSize, 'One size'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: kind == k,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                selectedColor: AppColors.purple,
                labelStyle: TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700, color: kind == k ? Colors.white : AppColors.ink),
                onSelected: (_) => setState(() {
                  _kindOverride = k;
                  _qaSizes.clear();
                }),
              ),
          ])
        else
        SegmentedButton<_SizeKind>(
          showSelectedIcon: false,
          // icons only fit next to the labels on bigger screens
          segments: [
            ButtonSegment(
                value: _SizeKind.clothing,
                label: const Text('Clothing'),
                icon: Screen.isPhone(context) ? null : const Icon(Icons.checkroom_rounded)),
            ButtonSegment(
                value: _SizeKind.shoes,
                label: const Text('Shoes'),
                icon: Screen.isPhone(context) ? null : const Icon(Icons.hiking_rounded)),
            ButtonSegment(
                value: _SizeKind.oneSize,
                label: const Text('One size'),
                icon: Screen.isPhone(context) ? null : const Icon(Icons.all_inclusive_rounded)),
          ],
          selected: {kind},
          onSelectionChanged: (v) => setState(() {
            _kindOverride = v.first;
            _qaSizes.clear();
          }),
        ),
        const SizedBox(height: 12),
        if (kind == _SizeKind.oneSize)
          const Text('Belts, caps and other one-size items get size "Free".',
              style: TextStyle(fontWeight: FontWeight.w600))
        else ...[
          Wrap(spacing: phone ? 6 : 8, runSpacing: phone ? 6 : 8, children: [
            for (final size in sizes)
              FilterChip(
                label: Text(size, style: TextStyle(fontWeight: FontWeight.w800, fontSize: phone ? 12 : 14)),
                selected: _qaSizes.contains(size),
                showCheckmark: false,
                visualDensity: phone ? VisualDensity.compact : null,
                materialTapTargetSize: phone ? MaterialTapTargetSize.shrinkWrap : null,
                padding: phone ? const EdgeInsets.symmetric(horizontal: 2) : null,
                selectedColor: AppColors.purple,
                labelStyle: TextStyle(color: _qaSizes.contains(size) ? Colors.white : AppColors.ink),
                onSelected: (on) => setState(() => on ? _qaSizes.add(size) : _qaSizes.remove(size)),
              ),
          ]),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => allSelected ? _qaSizes.clear() : _qaSizes.addAll(sizes)),
              child: Text(allSelected ? 'Clear all' : 'Select all'),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          // phones: color + stock side by side on one line, button underneath
          SizedBox(
            width: phone ? double.infinity : 320,
            child: Row(children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _qaColor,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Color', hintText: 'e.g. Black', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _qaStock,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Stock', hintText: 'per size', isDense: true),
                ),
              ),
            ]),
          ),
          SizedBox(
            width: phone ? double.infinity : 200,
            child: GradientButton(
              label: kind == _SizeKind.oneSize
                  ? 'Add one size'
                  : 'Add ${_qaSizes.length} size${_qaSizes.length == 1 ? '' : 's'}',
              icon: Icons.add_rounded,
              height: phone ? 42 : 46,
              onPressed: _quickAdd,
            ),
          ),
        ]),
      ]),
    );
  }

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
      isNewArrival: _isNewArrival,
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
                  padding: EdgeInsets.symmetric(horizontal: Screen.isPhone(context) ? 12 : 20),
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
                                onChanged: (v) => setState(() {
                                  _categoryId = v;
                                  _kindOverride = null; // re-guess sizes for the new category
                                  _qaSizes.clear();
                                }),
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
                              helperText: 'Used for every variant unless a variant has its own price',
                              helperMaxLines: 2,
                            ),
                            validator: (v) => _price(v),
                          ),
                          const SizedBox(height: 6),
                          _ToggleRow(
                            icon: Icons.visibility_rounded,
                            title: 'Visible in shop',
                            subtitle: 'Turn off to hide without deleting',
                            value: _isActive,
                            onChanged: (v) => setState(() => _isActive = v),
                          ),
                          _ToggleRow(
                            icon: Icons.auto_awesome_rounded,
                            title: 'Show in "New arrivals"',
                            subtitle: 'Pinned first. Max 5 shown; newest fill the rest.',
                            value: _isNewArrival,
                            onChanged: (v) => setState(() => _isNewArrival = v),
                          ),
                        ]),
                      ),
                      _Section(
                        title: 'Variants & stock',
                        subtitle: 'One row per size + color. Use Quick add, then adjust any row below.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _quickAddPanel(),
                            if (_variants.isNotEmpty && !_variants.every(_isBlank))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text('${_variants.where((v) => !_isBlank(v)).length} variant(s) · '
                                    'total stock ${_variants.fold<int>(0, (t, v) => t + (int.tryParse(v.stock.text) ?? 0))}',
                                    style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                              ),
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
                                label: const Text('Add a row manually'),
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
        color: AppColors.surface,
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: EdgeInsets.all(Screen.isPhone(context) ? 12 : 16),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceTint.withValues(alpha: 0.5),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // header: "Variant 1" + delete, so the bin no longer floats next to the fields
        Row(children: [
          Text('Variant ${index + 1}', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
          const Spacer(),
          IconButton(
            visualDensity: VisualDensity.compact,
            iconSize: 20,
            tooltip: canRemove ? 'Remove variant' : 'At least one variant is needed',
            onPressed: canRemove ? onRemove : null,
            icon: Icon(Icons.delete_outline_rounded, color: canRemove ? AppColors.dangerText : AppColors.faint),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          // equal-width grid: 2 columns on phones, 3 on tablets, 5 in one line on wide screens
          child: LayoutBuilder(builder: (context, c) {
            const gap = 10.0;
            final cols = c.maxWidth >= 700 ? 5 : (c.maxWidth >= 420 ? 3 : 2);
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            Widget field(TextEditingController ctrl, String label,
                    {FormFieldValidator<String>? validator,
                    List<TextInputFormatter>? formatters,
                    TextInputType? keyboard,
                    double? width}) =>
                SizedBox(
                  width: width ?? w,
                  child: TextFormField(
                    controller: ctrl,
                    keyboardType: keyboard,
                    inputFormatters: formatters,
                    decoration: InputDecoration(labelText: label, isDense: true),
                    validator: validator,
                  ),
                );
            return Wrap(spacing: gap, runSpacing: gap, children: [
              field(draft.size, 'Size *', validator: requiredV),
              field(draft.color, 'Color *', validator: requiredV),
              field(draft.stock, 'Stock *', validator: stockV, formatters: digitsOnly, keyboard: TextInputType.number),
              field(draft.price, 'Own price (৳)',
                  validator: priceV,
                  formatters: numberOnly,
                  keyboard: const TextInputType.numberWithOptions(decimal: true)),
              // 2 columns: SKU takes the full last line instead of sitting alone on the left
              field(draft.sku, 'SKU / code (optional)', width: cols == 2 ? c.maxWidth : w),
            ]);
          }),
        ),
      ]),
    );
  }
}

/// Compact on/off row (smaller than SwitchListTile on phones)
class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final phone = Screen.isPhone(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: phone ? 6 : 8),
        child: Row(children: [
          Icon(icon, size: phone ? 18 : 22, color: value ? AppColors.pink : AppColors.faint),
          SizedBox(width: phone ? 8 : 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: phone ? 13.5 : 15)),
              Text(subtitle, style: TextStyle(color: AppColors.muted, fontSize: phone ? 11.5 : 12.5)),
            ]),
          ),
          const SizedBox(width: 6),
          Transform.scale(
            scale: phone ? 0.78 : 0.9,
            child: Switch(
              value: value,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: onChanged,
            ),
          ),
        ]),
      ),
    );
  }
}
