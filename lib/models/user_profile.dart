import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';
import 'order.dart';

class UserProfile {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // 'customer' | 'admin' (admin is set by hand in Firebase console)
  final List<ShippingAddress> addresses;

  UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.role = Roles.customer,
    this.addresses = const [],
  });

  bool get isAdmin => role == Roles.admin;

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return UserProfile(
      uid: doc.id,
      name: m['name'] as String? ?? '',
      email: m['email'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      role: m['role'] as String? ?? Roles.customer,
      addresses: (m['addresses'] as List? ?? const [])
          .map((e) => ShippingAddress.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  /// Used only when creating the profile. Role is always 'customer' here
  /// (security rules reject anything else).
  Map<String, dynamic> toCreateMap() => {
    'name': name,
    'email': email,
    'phone': phone,
    'role': Roles.customer,
    'addresses': addresses.map((a) => a.toMap()).toList(),
    'createdAt': FieldValue.serverTimestamp(),
  };
}