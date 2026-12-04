import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus { pending, confirmed, shipped, delivered, cancelled }

class OrderItem {
  final String productId;
  final String variantId;
  final String name;
  final String size;
  final String color;
  final String image;
  final double price; // price shown to customer at checkout
  final int qty;

  OrderItem({
    required this.productId,
    required this.variantId,
    required this.name,
    required this.size,
    required this.color,
    required this.image,
    required this.price,
    required this.qty,
  });

  double get lineTotal => price * qty;

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'variantId': variantId,
    'name': name,
    'size': size,
    'color': color,
    'image': image,
    'price': price,
    'qty': qty,
  };

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
    productId: m['productId'],
    variantId: m['variantId'],
    name: m['name'] ?? '',
    size: m['size'] ?? '',
    color: m['color'] ?? '',
    image: m['image'] ?? '',
    price: (m['price'] as num).toDouble(),
    qty: (m['qty'] as num).toInt(),
  );
}

class ShippingAddress {
  final String name;
  final String phone;
  final String address;
  final String city;

  ShippingAddress({required this.name, required this.phone, required this.address, required this.city});

  Map<String, dynamic> toMap() => {'name': name, 'phone': phone, 'address': address, 'city': city};

  factory ShippingAddress.fromMap(Map<String, dynamic> m) =>
      ShippingAddress(name: m['name'] ?? '', phone: m['phone'] ?? '', address: m['address'] ?? '', city: m['city'] ?? '');
}

class ShopOrder {
  final String id;
  final String userId;
  final List<OrderItem> items;
  final ShippingAddress shipping;
  final String deliveryZone; // 'inside_dhaka' | 'outside_dhaka'
  final double deliveryCharge;
  final double subtotal;
  final double total;
  final OrderStatus status;
  final bool seenByAdmin;
  final DateTime? createdAt;

  ShopOrder({
    required this.id,
    required this.userId,
    required this.items,
    required this.shipping,
    required this.deliveryZone,
    required this.deliveryCharge,
    required this.subtotal,
    required this.total,
    required this.status,
    required this.seenByAdmin,
    this.createdAt,
  });

  factory ShopOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return ShopOrder(
      id: doc.id,
      userId: m['userId'],
      items: (m['items'] as List).map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e))).toList(),
      shipping: ShippingAddress.fromMap(Map<String, dynamic>.from(m['shipping'])),
      deliveryZone: m['deliveryZone'],
      deliveryCharge: (m['deliveryCharge'] as num).toDouble(),
      subtotal: (m['subtotal'] as num).toDouble(),
      total: (m['total'] as num).toDouble(),
      status: OrderStatus.values.byName(m['status']),
      seenByAdmin: m['seenByAdmin'] ?? false,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}