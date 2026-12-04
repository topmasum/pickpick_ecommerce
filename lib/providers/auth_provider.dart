import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

/// Holds the logged-in user and their Firestore profile (incl. role).
/// The router listens to this to protect /checkout, /orders, /profile and /admin.
class AuthProvider extends ChangeNotifier {
  final AuthService service;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;

  User? user;
  UserProfile? profile;
  bool loading = true; // true until we know who is logged in

  AuthProvider(this.service) {
    _authSub = service.authChanges.listen(_onAuthChanged);
  }

  bool get isLoggedIn => user != null;
  bool get isAdmin => profile?.isAdmin ?? false;

  void _onAuthChanged(User? u) {
    user = u;
    profile = null;
    _profileSub?.cancel();

    if (u == null) {
      loading = false;
      notifyListeners();
      return;
    }

    loading = true;
    notifyListeners();
    _profileSub = FirebaseFirestore.instance.collection(Col.users).doc(u.uid).snapshots().listen(
          (snap) {
        profile = snap.exists ? UserProfile.fromDoc(snap) : null;
        loading = false;
        notifyListeners();
      },
      onError: (_) {
        loading = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}