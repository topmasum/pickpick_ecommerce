import 'order.dart';

class CartItem {
  final String productId;
  final String variantId;
  final String name;
  final String size;
  final String color;
  final String image;
  final double price;
  final int maxStock; // stock when added; real check happens at checkout
  int qty;

  CartItem({
    required this.productId,
    required this.variantId,
    required this.name,
    required this.size,
    required this.color,
    required this.image,
    required this.price,
    required this.maxStock,
    required this.qty,
  });

  String get key => '$productId|$variantId';
  double get lineTotal => price * qty;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'variantId': variantId,
    'name': name,
    'size': size,
    'color': color,
    'image': image,
    'price': price,
    'maxStock': maxStock,
    'qty': qty,
  };

  factory CartItem.fromJson(Map<String, dynamic> m) => CartItem(
    productId: m['productId'],
    variantId: m['variantId'],
    name: m['name'] ?? '',
    size: m['size'] ?? '',
    color: m['color'] ?? '',
    image: m['image'] ?? '',
    price: (m['price'] as num).toDouble(),
    maxStock: (m['maxStock'] as num?)?.toInt() ?? 99,
    qty: (m['qty'] as num).toInt(),
  );

  OrderItem toOrderItem() => OrderItem(
    productId: productId,
    variantId: variantId,
    name: name,
    size: size,
    color: color,
    image: image,
    price: price,
    qty: qty,
  );
}