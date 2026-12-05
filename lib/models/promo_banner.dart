import 'package:cloud_firestore/cloud_firestore.dart';

/// A home-page banner slide managed by the admin.
class PromoBanner {
  final String id;
  final String image; // Cloudinary URL (wide image works best, e.g. 1600x700)
  final String title;
  final String subtitle;
  final String categoryId; // '' = no link
  final int sortOrder;
  final bool isActive;

  PromoBanner({
    required this.id,
    required this.image,
    this.title = '',
    this.subtitle = '',
    this.categoryId = '',
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory PromoBanner.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return PromoBanner(
      id: doc.id,
      image: m['image'] as String? ?? '',
      title: m['title'] as String? ?? '',
      subtitle: m['subtitle'] as String? ?? '',
      categoryId: m['categoryId'] as String? ?? '',
      sortOrder: (m['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: m['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'image': image,
        'title': title,
        'subtitle': subtitle,
        'categoryId': categoryId,
        'sortOrder': sortOrder,
        'isActive': isActive,
      };
}
