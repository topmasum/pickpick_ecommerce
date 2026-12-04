import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import '../models/product.dart';

/// Cart saved on the device, so guests keep their cart before logging in.
class CartProvider extends ChangeNotifier {
  static const _key = 'cart_v1';
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get count => _items.fold(0, (s, i) => s + i.qty);
  double get subtotal => _items.fold(0, (s, i) => s + i.lineTotal);
  bool get isEmpty => _items.isEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      _items
        ..clear()
        ..addAll(list.map((e) => CartItem.fromJson(Map<String, dynamic>.from(e))));
    } catch (_) {
      await prefs.remove(_key); // corrupted cart -> start fresh
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_items.map((i) => i.toJson()).toList()));
  }

  /// Returns false if the requested quantity is more than stock.
  bool add(Product p, Variant v, {int qty = 1}) {
    final key = '${p.id}|${v.id}';
    final i = _items.indexWhere((e) => e.key == key);
    final newQty = (i >= 0 ? _items[i].qty : 0) + qty;
    if (newQty > v.stock) return false;

    if (i >= 0) {
      _items[i].qty = newQty;
    } else {
      _items.add(CartItem(
        productId: p.id,
        variantId: v.id,
        name: p.name,
        size: v.size,
        color: v.color,
        image: p.images.isNotEmpty ? p.images.first : '',
        price: p.priceOf(v),
        maxStock: v.stock,
        qty: qty,
      ));
    }
    _save();
    notifyListeners();
    return true;
  }

  void setQty(String key, int qty) {
    final i = _items.indexWhere((e) => e.key == key);
    if (i < 0) return;
    if (qty <= 0) {
      _items.removeAt(i);
    } else {
      _items[i].qty = qty.clamp(1, _items[i].maxStock);
    }
    _save();
    notifyListeners();
  }

  void remove(String key) => setQty(key, 0);

  void clear() {
    _items.clear();
    _save();
    notifyListeners();
  }

  List<OrderItem> toOrderItems() => _items.map((i) => i.toOrderItem()).toList();
}