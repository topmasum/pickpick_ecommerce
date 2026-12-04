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
    this.createdAt,
  });

  double priceOf(Variant v) => v.price ?? basePrice;
  int get totalStock => variants.fold(0, (s, v) => s + v.stock);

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
    'createdAt': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
  };
}