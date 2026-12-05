import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../models/category.dart';
import '../../models/promo_banner.dart';
import '../../services/banner_service.dart';
import '../../services/category_service.dart';
import '../../services/cloudinary_services.dart';
import '../../widgets/image_picker_grid.dart';
import '../../widgets/ui_kit.dart';
import 'admin_shell.dart';

/// Admin: manage the home-page banner slider.
class AdminBannersScreen extends StatefulWidget {
  const AdminBannersScreen({super.key});

  @override
  State<AdminBannersScreen> createState() => _AdminBannersScreenState();
}

class _AdminBannersScreenState extends State<AdminBannersScreen> {
  final _service = BannerService();
  final _stream = BannerService().watchAll();
  final _categoryStream = CategoryService().watchAll();

  Future<void> _edit(List<Category> cats, {PromoBanner? existing, required int nextOrder}) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final subtitle = TextEditingController(text: existing?.subtitle ?? '');
    final order = TextEditingController(text: '${existing?.sortOrder ?? nextOrder}');
    var image = existing?.image ?? '';
    var categoryId = existing?.categoryId ?? '';
    var active = existing?.isActive ?? true;
    var uploading = false;
    String? error;

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          scrollable: true,
          title: Text(existing == null ? 'New banner' : 'Edit banner'),
          content: SizedBox(
            width: Screen.dialogWidth(context, max: 420),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Banner image *', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Wide picture works best (about 1600 × 960).',
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 8),
                ImagePickerGrid(
                  images: image.isEmpty ? const [] : [image],
                  maxImages: 1,
                  onChanged: (urls) => setD(() => image = urls.isEmpty ? '' : urls.first),
                  onUploadingChanged: (u) => setD(() => uploading = u),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Title (optional)', hintText: 'e.g. Winter Collection'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: subtitle,
                  decoration: const InputDecoration(labelText: 'Subtitle (optional)', hintText: 'e.g. New jackets are here'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true, // long names get "…" instead of overflowing
                  initialValue: cats.any((x) => x.id == categoryId) ? categoryId : '',
                  decoration: const InputDecoration(labelText: 'When tapped, open'),
                  items: [
                    const DropdownMenuItem(
                        value: '', child: Text('Nothing (just a picture)', overflow: TextOverflow.ellipsis)),
                    for (final cat in cats)
                      DropdownMenuItem(
                          value: cat.id, child: Text('Category: ${cat.name}', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setD(() => categoryId = v ?? ''),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: order,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Display order', helperText: 'Lower shows first'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show on home page'),
                  value: active,
                  onChanged: (v) => setD(() => active = v),
                ),
                if (error != null) Text(error!, style: TextStyle(color: AppColors.dangerText)),
              ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(90, 40)),
              onPressed: uploading
                  ? null
                  : () {
                      if (image.isEmpty) {
                        setD(() => error = 'Upload a banner image first.');
                        return;
                      }
                      Navigator.pop(c, true);
                    },
              child: Text(uploading ? 'Uploading…' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final b = PromoBanner(
        id: existing?.id ?? '',
        image: image,
        title: title.text.trim(),
        subtitle: subtitle.text.trim(),
        categoryId: categoryId,
        sortOrder: int.tryParse(order.text) ?? nextOrder,
        isActive: active,
      );
      if (existing == null) {
        await _service.create(b);
      } else {
        await _service.update(b);
      }
    }
  }

  Future<void> _delete(PromoBanner b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete banner?'),
        content: const Text('It will be removed from the home page.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await _service.delete(b.id);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Category>>(
      stream: _categoryStream,
      builder: (context, catSnap) {
        final cats = catSnap.data ?? const <Category>[];
        final catNames = {for (final c in cats) c.id: c.name};
        return StreamBuilder<List<PromoBanner>>(
          stream: _stream,
          builder: (context, snap) {
            final banners = snap.data ?? const <PromoBanner>[];
            final nextOrder =
                banners.isEmpty ? 1 : banners.map((b) => b.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
            return Scaffold(
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () => _edit(cats, nextOrder: nextOrder),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add banner'),
              ),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AdminPageHeader(title: 'Home banners'),
                  Expanded(
                    child: snap.hasError
                        ? Center(child: Text('Error: ${snap.error}'))
                        : !snap.hasData
                            ? const Center(child: CircularProgressIndicator())
                            : banners.isEmpty
                                ? const EmptyState(
                                    icon: Icons.view_carousel_rounded,
                                    title: 'No banners yet',
                                    message: 'Add sliding banners for the top of the home page.',
                                  )
                                : ListView(
                                    padding: EdgeInsets.fromLTRB(
                                        Screen.isPhone(context) ? 14 : 20, 0, Screen.isPhone(context) ? 14 : 20, 100),
                                    children: [
                                      for (var i = 0; i < banners.length; i++)
                                        FadeSlideIn(
                                          delay: FadeSlideIn.stagger(i),
                                          child: _BannerTile(
                                            banner: banners[i],
                                            linkName: catNames[banners[i].categoryId],
                                            onEdit: () => _edit(cats, existing: banners[i], nextOrder: nextOrder),
                                            onToggle: (v) => _service.setActive(banners[i].id, v),
                                            onDelete: () => _delete(banners[i]),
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
      },
    );
  }
}

class _BannerTile extends StatelessWidget {
  final PromoBanner banner;
  final String? linkName;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _BannerTile({
    required this.banner,
    required this.linkName,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final phone = Screen.isPhone(context);
    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(banner.title.isEmpty ? '(No title)' : banner.title,
          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
      Text(
        'Order ${banner.sortOrder} · ${linkName == null ? 'No link' : 'Opens $linkName'}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: AppColors.muted, fontSize: 12.5),
      ),
    ]);
    final controls = Row(mainAxisSize: MainAxisSize.min, children: [
      Tooltip(
        message: banner.isActive ? 'Showing on home page' : 'Hidden',
        child: Switch(value: banner.isActive, onChanged: onToggle),
      ),
      IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline_rounded), onPressed: onDelete),
    ]);
    // phones: picture on top (full width), text + switch + delete underneath
    if (phone) {
      return SoftCard(
        padding: const EdgeInsets.all(10),
        onTap: onEdit,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 5 / 2,
              child: banner.image.isEmpty
                  ? Container(decoration: BoxDecoration(gradient: AppGradients.soft))
                  : CachedNetworkImage(imageUrl: CloudinaryService.thumb(banner.image, width: 800), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [Expanded(child: info), controls]),
        ]),
      );
    }
    return SoftCard(
        padding: const EdgeInsets.all(12),
        onTap: onEdit,
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: phone ? 88 : 160,
              height: phone ? 52 : 70,
              child: banner.image.isEmpty
                  ? Container(decoration: BoxDecoration(gradient: AppGradients.soft))
                  : CachedNetworkImage(imageUrl: CloudinaryService.thumb(banner.image, width: 400), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: info),
          controls,
        ]),
      );
  }
}
