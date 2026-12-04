import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  final String id;
  final String name; // e.g. Clothing, Shoes, Belts, Caps
  final String image;
  final int sortOrder;

  Category({required this.id, required this.name, this.image = '', this.sortOrder = 0});

  factory Category.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return Category(
      id: doc.id,
      name: m['name'] as String? ?? '',
      image: m['image'] as String? ?? '',
      sortOrder: (m['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'image': image, 'sortOrder': sortOrder};
}