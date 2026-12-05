import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/order.dart';
import '../models/product.dart';

class OrderService {
  final _db = FirebaseFirestore.instance;

  /// Customer places a COD order. Login is required (enforced by rules too).
  /// Stock is only CHECKED here; it is reduced when the admin confirms
  /// (customers are not allowed to write to products).
  Future<String> placeOrder({
    required List<OrderItem> items,
    required ShippingAddress shipping,
    required String deliveryZone, // 'inside_dhaka' | 'outside_dhaka'
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Please log in to place your order.');
    if (items.isEmpty) throw Exception('Cart is empty.');

    // Re-read products so the order uses current prices and real stock
    final checked = <OrderItem>[];
    for (final item in items) {
      DocumentSnapshot<Map<String, dynamic>> snap;
      try {
        snap = await _db.collection('products').doc(item.productId).get();
      } on FirebaseException {
        // Hidden products can't be read by customers (security rules) -> treat as unavailable
        throw Exception('${item.name} is no longer available. Remove it from your cart.');
      }
      if (!snap.exists) throw Exception('${item.name} is no longer available. Remove it from your cart.');
      final p = Product.fromDoc(snap);
      final v = p.variantById(item.variantId);
      if (!p.isActive || v == null) throw Exception('${item.name} is no longer available.');
      if (v.stock < item.qty) {
        throw Exception('Only ${v.stock} left of ${p.name} (${v.size}/${v.color}).');
      }
      checked.add(OrderItem(
        productId: p.id,
        variantId: v.id,
        name: p.name,
        size: v.size,
        color: v.color,
        image: p.images.isNotEmpty ? p.images.first : '',
        price: p.priceOf(v),
        qty: item.qty,
      ));
    }

    final settings = await _db.collection('settings').doc('delivery').get();
    final deliveryCharge = (settings.data()?[deliveryZone] as num?)?.toDouble();
    if (deliveryCharge == null) throw Exception('Delivery charge not set by admin.');

    final subtotal = checked.fold<double>(0, (s, i) => s + i.lineTotal);

    final ref = await _db.collection('orders').add({
      'userId': user.uid,
      'items': checked.map((i) => i.toMap()).toList(),
      'productIds': checked.map((i) => i.productId).toSet().toList(), // used by review rules
      'shipping': shipping.toMap(),
      'deliveryZone': deliveryZone,
      'deliveryCharge': deliveryCharge,
      'subtotal': subtotal,
      'total': subtotal + deliveryCharge,
      'paymentMethod': 'COD',
      'status': 'pending',
      'seenByAdmin': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Live view of one order (customer: own orders only, by security rules)
  Stream<ShopOrder?> watchOrder(String orderId) => _db
      .collection('orders')
      .doc(orderId)
      .snapshots()
      .map((s) => s.exists ? ShopOrder.fromDoc(s) : null);

  /// Customer can cancel only their own PENDING order (enforced by rules)
  Future<void> cancelMyOrder(String orderId) =>
      _db.collection('orders').doc(orderId).update({'status': 'cancelled'});

  Stream<List<ShopOrder>> myOrders(String uid) => _db
      .collection('orders')
      .where('userId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(ShopOrder.fromDoc).toList());

  // ---------------- Admin ----------------

  /// Live count for the new-order badge. Only fires while the admin page is open.
  Stream<List<ShopOrder>> watchUnseenOrders() => _db
      .collection('orders')
      .where('seenByAdmin', isEqualTo: false)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(ShopOrder.fromDoc).toList());

  Stream<List<ShopOrder>> allOrders() => _db
      .collection('orders')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(ShopOrder.fromDoc).toList());

  Future<void> markSeen(String orderId) =>
      _db.collection('orders').doc(orderId).update({'seenByAdmin': true});

  /// Returns a list of problems (price changed / tampered) for the admin to review
  /// before confirming. Empty list = order matches current catalog prices.
  Future<List<String>> verifyPrices(ShopOrder order) async {
    final problems = <String>[];
    double subtotal = 0;
    for (final item in order.items) {
      final snap = await _db.collection('products').doc(item.productId).get();
      if (!snap.exists) {
        problems.add('${item.name}: product deleted');
        continue;
      }
      final p = Product.fromDoc(snap);
      final v = p.variantById(item.variantId);
      if (v == null) {
        problems.add('${item.name}: variant removed');
        continue;
      }
      final real = p.priceOf(v);
      if (real != item.price) problems.add('${item.name}: ordered at ${item.price}, current price $real');
      subtotal += real * item.qty;
    }
    if (subtotal + order.deliveryCharge != order.total) {
      problems.add('Total mismatch: order says ${order.total}, recalculated ${subtotal + order.deliveryCharge}');
    }
    return problems;
  }

  /// Confirm order and reduce stock atomically. Fails if any variant is out of stock.
  Future<void> confirmOrder(String orderId) async {
    await _db.runTransaction((tx) async {
      final orderRef = _db.collection('orders').doc(orderId);
      final orderSnap = await tx.get(orderRef);
      final order = ShopOrder.fromDoc(orderSnap);
      if (order.status != OrderStatus.pending) throw Exception('Order is not pending.');

      // All reads first (Firestore transaction rule), then writes
      final productIds = order.items.map((i) => i.productId).toSet();
      final products = <String, Product>{};
      for (final id in productIds) {
        final snap = await tx.get(_db.collection('products').doc(id));
        if (!snap.exists) throw Exception('A product in this order was deleted.');
        products[id] = Product.fromDoc(snap);
      }

      for (final item in order.items) {
        final p = products[item.productId]!;
        final idx = p.variants.indexWhere((v) => v.id == item.variantId);
        if (idx < 0) throw Exception('${item.name}: variant removed.');
        final v = p.variants[idx];
        if (v.stock < item.qty) throw Exception('Not enough stock for ${p.name} (${v.size}/${v.color}).');
        p.variants[idx] = v.copyWith(stock: v.stock - item.qty);
      }

      for (final p in products.values) {
        tx.update(_db.collection('products').doc(p.id),
            {'variants': p.variants.map((v) => v.toMap()).toList()});
      }
      tx.update(orderRef, {'status': 'confirmed', 'seenByAdmin': true});
    });
  }
  /// Admin cancel. If stock was already reduced (confirmed/shipped), put it back.
  Future<void> cancelOrderAdmin(String orderId) async {
    await _db.runTransaction((tx) async {
      final orderRef = _db.collection('orders').doc(orderId);
      final order = ShopOrder.fromDoc(await tx.get(orderRef));
      if (order.status == OrderStatus.cancelled || order.status == OrderStatus.delivered) {
        throw Exception('This order is already ${order.status.name}.');
      }
      final restock = order.status == OrderStatus.confirmed || order.status == OrderStatus.shipped;

      final products = <String, Product>{};
      if (restock) {
        for (final id in order.items.map((i) => i.productId).toSet()) {
          final snap = await tx.get(_db.collection('products').doc(id));
          if (snap.exists) products[id] = Product.fromDoc(snap); // deleted products are skipped
        }
        for (final item in order.items) {
          final p = products[item.productId];
          if (p == null) continue;
          final idx = p.variants.indexWhere((v) => v.id == item.variantId);
          if (idx < 0) continue;
          p.variants[idx] = p.variants[idx].copyWith(stock: p.variants[idx].stock + item.qty);
        }
        for (final p in products.values) {
          tx.update(_db.collection('products').doc(p.id),
              {'variants': p.variants.map((v) => v.toMap()).toList()});
        }
      }
      tx.update(orderRef, {'status': 'cancelled', 'seenByAdmin': true});
    });
  }

  Future<void> setStatus(String orderId, OrderStatus status) =>
      _db.collection('orders').doc(orderId).update({'status': status.name});
}