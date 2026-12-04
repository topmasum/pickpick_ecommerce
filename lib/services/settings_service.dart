import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';

class DeliveryCharges {
  final double insideDhaka;
  final double outsideDhaka;
  const DeliveryCharges({required this.insideDhaka, required this.outsideDhaka});

  double forZone(String zone) => zone == DeliveryZone.insideDhaka ? insideDhaka : outsideDhaka;
}

class SettingsService {
  final _delivery = FirebaseFirestore.instance.collection(Col.settings).doc('delivery');

  /// null = admin has not set the charges yet
  Stream<DeliveryCharges?> watchDelivery() => _delivery.snapshots().map((s) {
    final m = s.data();
    final inside = (m?[DeliveryZone.insideDhaka] as num?)?.toDouble();
    final outside = (m?[DeliveryZone.outsideDhaka] as num?)?.toDouble();
    if (inside == null || outside == null) return null;
    return DeliveryCharges(insideDhaka: inside, outsideDhaka: outside);
  });

  Future<void> saveDelivery({required double insideDhaka, required double outsideDhaka}) => _delivery.set({
    DeliveryZone.insideDhaka: insideDhaka,
    DeliveryZone.outsideDhaka: outsideDhaka,
  }, SetOptions(merge: true));
}