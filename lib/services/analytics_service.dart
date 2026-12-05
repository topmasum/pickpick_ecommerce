import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';
import '../models/order.dart';

/// Read-only data for the admin Analytics page.
class AnalyticsService {
  final _db = FirebaseFirestore.instance;

  /// Every order created in [year] (local time), live.
  /// Range on one field only -> no extra Firestore index needed.
  Stream<List<ShopOrder>> ordersOfYear(int year) => _db
      .collection(Col.orders)
      .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime(year)))
      .where('createdAt', isLessThan: Timestamp.fromDate(DateTime(year + 1)))
      .snapshots()
      .map((s) => s.docs.map(ShopOrder.fromDoc).toList());
}

/// Orders that count as a sale: confirmed by admin and not cancelled.
/// (Pending = not confirmed yet, cancelled = no sale.)
bool countsAsSale(ShopOrder o) =>
    o.status == OrderStatus.confirmed || o.status == OrderStatus.shipped || o.status == OrderStatus.delivered;
