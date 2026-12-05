import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';
import '../models/product.dart';

class ProductService {
  final _col = FirebaseFirestore.instance.collection(Col.products);

  /// Admin: every product, newest first
  Stream<List<Product>> watchAll() => _col
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Product.fromDoc).toList());

  /// Customers: only active products (the isActive filter is REQUIRED by the security rules)
  Stream<List<Product>> watchActive({String? categoryId}) {
    Query<Map<String, dynamic>> q = _col.where('isActive', isEqualTo: true);
    if (categoryId != null) q = q.where('categoryId', isEqualTo: categoryId);
    return q
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Product.fromDoc).toList());
  }

  /// Live product (stock updates instantly). Errors if the product is hidden (rules).
  Stream<Product?> watchById(String id) =>
      _col.doc(id).snapshots().map((s) => s.exists ? Product.fromDoc(s) : null);

  Future<Product?> getById(String id) async {
    final snap = await _col.doc(id).get();
    return snap.exists ? Product.fromDoc(snap) : null;
  }

  Future<String> create(Product p) async => (await _col.add(p.toMap())).id;

  /// Keeps the original createdAt
  Future<void> update(Product p) {
    final data = p.toMap()..remove('createdAt');
    return _col.doc(p.id).update(data);
  }

  Future<void> setActive(String id, bool active) => _col.doc(id).update({'isActive': active});

  Future<void> setNewArrival(String id, bool value) => _col.doc(id).update({'isNewArrival': value});

  Future<void> delete(String id) => _col.doc(id).delete();

  Future<bool> categoryHasProducts(String categoryId) async {
    final snap = await _col.where('categoryId', isEqualTo: categoryId).limit(1).get();
    return snap.docs.isNotEmpty;
  }
}
