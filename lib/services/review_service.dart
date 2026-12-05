import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants.dart';
import '../models/order.dart';
import '../models/review.dart';

class ReviewService {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String productId) =>
      _db.collection(Col.products).doc(productId).collection('reviews');

  /// All reviews of a product, newest first (anyone can read)
  Stream<List<Review>> watch(String productId) => _col(productId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Review.fromDoc).toList());

  /// Admin: every review of every product, newest first.
  /// Sorted here (not in the query) so no extra Firestore index is needed.
  Stream<List<Review>> watchAllProducts() => _db.collectionGroup('reviews').snapshots().map((s) {
        final list = s.docs.map(Review.fromDoc).toList();
        list.sort((a, b) => (b.createdAt ?? DateTime(2100)).compareTo(a.createdAt ?? DateTime(2100)));
        return list;
      });

  /// The logged-in customer's own review of one product (null = not reviewed yet)
  Stream<Review?> watchMine(String productId, String uid) =>
      _col(productId).doc(uid).snapshots().map((d) => d.exists ? Review.fromDoc(d) : null);

  /// The id of a DELIVERED order of the logged-in customer that contains this
  /// product, or null if they haven't received it yet (= can't review).
  Future<String?> deliveredOrderFor(String productId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final snap = await _db.collection(Col.orders).where('userId', isEqualTo: user.uid).get();
    for (final doc in snap.docs) {
      final o = ShopOrder.fromDoc(doc);
      if (o.status == OrderStatus.delivered && o.items.any((i) => i.productId == productId)) {
        return o.id;
      }
    }
    return null;
  }

  /// Create or update the customer's own review (one per product)
  Future<void> save({
    required String productId,
    required String orderId,
    required String userName,
    required int rating,
    required String comment,
    required bool isNew,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Please log in to write a review.');
    if (rating < 1 || rating > 5) throw Exception('Please choose 1 to 5 stars.');
    final data = <String, dynamic>{
      'userId': user.uid,
      'userName': userName.trim().isEmpty ? 'Customer' : userName.trim(),
      'rating': rating,
      'comment': comment.trim(),
      'orderId': orderId,
      'updatedAt': FieldValue.serverTimestamp(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
    await _col(productId).doc(user.uid).set(data, SetOptions(merge: true));
  }

  /// Customer deletes their own review, or admin deletes any review
  Future<void> delete(String productId, String userId) => _col(productId).doc(userId).delete();
}
