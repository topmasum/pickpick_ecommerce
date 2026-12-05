import 'package:cloud_firestore/cloud_firestore.dart';

/// One customer review, stored at products/{productId}/reviews/{userId}
/// (doc id = user id, so each customer has at most one review per product).
class Review {
  final String productId; // parent product (from the document path)
  final String userId;
  final String userName;
  final int rating; // 1..5
  final String comment;
  final String orderId; // the delivered order that proves the purchase
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Review({
    this.productId = '',
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.orderId,
    this.createdAt,
    this.updatedAt,
  });

  factory Review.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return Review(
      productId: doc.reference.parent.parent?.id ?? '',
      userId: doc.id,
      userName: m['userName'] as String? ?? 'Customer',
      rating: (m['rating'] as num? ?? 0).toInt(),
      comment: m['comment'] as String? ?? '',
      orderId: m['orderId'] as String? ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (m['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Average + how many reviews gave each star (for the summary bars)
class RatingStats {
  final double average;
  final int count;
  final Map<int, int> perStar; // 5 -> n, 4 -> n ...

  const RatingStats(this.average, this.count, this.perStar);

  factory RatingStats.of(List<Review> reviews) {
    final per = {for (var s = 1; s <= 5; s++) s: 0};
    var sum = 0;
    for (final r in reviews) {
      if (r.rating < 1 || r.rating > 5) continue;
      per[r.rating] = per[r.rating]! + 1;
      sum += r.rating;
    }
    final n = per.values.fold<int>(0, (a, b) => a + b);
    return RatingStats(n == 0 ? 0 : sum / n, n, per);
  }
}
