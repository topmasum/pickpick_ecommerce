import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/promo_banner.dart';

class BannerService {
  final _col = FirebaseFirestore.instance.collection('banners');

  /// All banners ordered for display. Filtering active ones happens on the
  /// device, so no extra Firestore index is needed.
  Stream<List<PromoBanner>> watchAll() => _col
      .orderBy('sortOrder')
      .snapshots()
      .map((s) => s.docs.map(PromoBanner.fromDoc).toList());

  Stream<List<PromoBanner>> watchActive() =>
      watchAll().map((list) => list.where((b) => b.isActive && b.image.isNotEmpty).toList());

  Future<void> create(PromoBanner b) => _col.add(b.toMap());
  Future<void> update(PromoBanner b) => _col.doc(b.id).update(b.toMap());
  Future<void> setActive(String id, bool v) => _col.doc(id).update({'isActive': v});
  Future<void> delete(String id) => _col.doc(id).delete();
}
