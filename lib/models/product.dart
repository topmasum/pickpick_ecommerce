import 'package:cloud_firestore/cloud_firestore.dart';

class Variant {
  final String id; // e.g. "m-black"
  final String size; // "M", "42", "Free"
  final String color;
  final double? price; // null = use product basePrice
  final int stock;
  final String sku;

  Variant({
    required this.id,
    required this.size,
    required this.color,
    this.price,
    required this.stock,
    this.sku = '',
  });

  factory Variant.fromMap(Map<String, dynamic> m) => Variant(
        id: m['id'] as String,
        size: m['size'] as String? ?? '',
        color: m['color'] as String? ?? '',
        price: (m['price'] as num?)?.toDouble(),
        stock: (m['stock'] as num?)?.toInt() ?? 0,
        sku: m['sku'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'size': size,
        'color': color,
        'price': price,
        'stock': stock,
        'sku': sku,
      };

  Variant copyWith({int? stock}) => Variant(
      id: id, size: size, color: color, price: price, stock: stock ?? this.stock, sku: sku);
}

class Product {
  final String id;
  final String name;
  final String description;
  final String categoryId;
  final double basePrice;
  final List<String> images; // Cloudinary secure_url values
  final List<Variant> variants;
  final bool isActive;
  final bool isNewArrival; // admin pinned it to the "New arrivals" row
  final DateTime? createdAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.basePrice,
    required this.images,
    required this.variants,
    this.isActive = true,
    this.isNewArrival = false,
    this.createdAt,
  });

  double priceOf(Variant v) => v.price ?? basePrice;
  int get totalStock => variants.fold(0, (s, v) => s + v.stock);

  /// Every size of this product in a sensible order (XS, S, M, L, XL… or 38, 39, 40…)
  /// with whether ANY color of that size is in stock. "Free" size is left out.
  List<({String size, bool available})> sizeAvailability() {
    final map = <String, bool>{};
    for (final v in variants) {
      final s = v.size.trim();
      if (s.isEmpty || s.toLowerCase() == 'free') continue;
      map[s] = (map[s] ?? false) || v.stock > 0;
    }
    final sizes = map.keys.toList()..sort(compareSizes);
    return [for (final s in sizes) (size: s, available: map[s]!)];
  }

  static const _letterOrder = ['XXS', 'XS', 'S', 'M', 'L', 'XL', 'XXL', '2XL', 'XXXL', '3XL', '4XL', '5XL'];

  /// Sorts letter sizes by real order, number sizes numerically, anything else alphabetically.
  static int compareSizes(String a, String b) {
    final la = _letterOrder.indexOf(a.toUpperCase());
    final lb = _letterOrder.indexOf(b.toUpperCase());
    if (la >= 0 && lb >= 0) return la.compareTo(lb);
    final na = double.tryParse(a);
    final nb = double.tryParse(b);
    if (na != null && nb != null) return na.compareTo(nb);
    if (la >= 0 || na != null) return -1;
    if (lb >= 0 || nb != null) return 1;
    return a.compareTo(b);
  }

  Variant? variantById(String id) {
    for (final v in variants) {
      if (v.id == id) return v;
    }
    return null;
  }

  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return Product(
      id: doc.id,
      name: m['name'] as String? ?? '',
      description: m['description'] as String? ?? '',
      categoryId: m['categoryId'] as String? ?? '',
      basePrice: (m['basePrice'] as num?)?.toDouble() ?? 0,
      images: List<String>.from(m['images'] ?? const []),
      variants: (m['variants'] as List? ?? const [])
          .map((e) => Variant.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      isActive: m['isActive'] as bool? ?? true,
      isNewArrival: m['isNewArrival'] as bool? ?? false,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'nameLower': name.toLowerCase(), // for simple prefix search
        'description': description,
        'categoryId': categoryId,
        'basePrice': basePrice,
        'images': images,
        'variants': variants.map((v) => v.toMap()).toList(),
        'isActive': isActive,
        'isNewArrival': isNewArrival,
        'createdAt': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
      };
}
