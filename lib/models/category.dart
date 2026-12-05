import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  final String id;
  final String name; // e.g. Clothing, Shoes, Belts, Caps
  final String image;
  final int sortOrder;

  /// true  = show every size, sold-out ones crossed out (good for shoes)
  /// false = show only sizes that are in stock (good for clothing)
  final bool showAllSizes;

  Category({
    required this.id,
    required this.name,
    this.image = '',
    this.sortOrder = 0,
    bool? showAllSizes,
  }) : showAllSizes = showAllSizes ?? guessShowAllSizes(name);

  /// Default when the admin hasn't chosen: shoe-type categories show all sizes.
  static bool guessShowAllSizes(String name) {
    final n = name.toLowerCase();
    return n.contains('shoe') || n.contains('sneaker') || n.contains('footwear') || n.contains('sandal');
  }

  factory Category.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return Category(
      id: doc.id,
      name: m['name'] as String? ?? '',
      image: m['image'] as String? ?? '',
      sortOrder: (m['sortOrder'] as num?)?.toInt() ?? 0,
      showAllSizes: m['showAllSizes'] as bool?,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'image': image,
        'sortOrder': sortOrder,
        'showAllSizes': showAllSizes,
      };
}
