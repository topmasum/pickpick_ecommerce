import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/category.dart';
import '../services/cloudinary_services.dart';
import 'ui_kit.dart';

/// Round category picture with a gradient ring. Selected = thicker pink ring.
class CategoryTile extends StatelessWidget {
  final Category? category; // null = "All"
  final bool selected;
  final VoidCallback onTap;
  final double size;

  const CategoryTile({super.key, required this.category, required this.onTap, this.selected = false, this.size = 72});

  @override
  Widget build(BuildContext context) {
    final c = category;
    final name = c?.name ?? 'All';
    return HoverLift(
      scale: 1.06,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: size + 16,
          child: Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: size,
              height: size,
              padding: EdgeInsets.all(selected ? 4 : 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: selected ? AppGradients.pink : AppGradients.brand,
                boxShadow: selected ? AppShadows.glow : null,
              ),
              child: Container(
                decoration: BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                padding: const EdgeInsets.all(2),
                child: ClipOval(
                  child: (c != null && c.image.isNotEmpty)
                      ? CachedNetworkImage(imageUrl: CloudinaryService.thumb(c.image, width: 200), fit: BoxFit.cover)
                      : Container(
                          decoration: BoxDecoration(gradient: AppGradients.soft),
                          alignment: Alignment.center,
                          child: c == null
                              ? Icon(Icons.grid_view_rounded, color: AppColors.ink)
                              : GradientText(
                                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                                  // brighter letters on dark cards, brand purple on light
                                  gradient: AppColors.isDark
                                      ? const LinearGradient(colors: [Color(0xFFE4D4FF), AppColors.pinkLight])
                                      : AppGradients.brand,
                                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                                ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                color: selected ? AppColors.pink : AppColors.text,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
