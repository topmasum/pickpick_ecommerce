import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../core/constants.dart';
import '../models/user_profile.dart';

/// Email/password + Google login.
/// Google uses Firebase Auth's own provider flow (popup on web, browser flow on
/// Android), so the separate google_sign_in package is not needed.
class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> registerWithEmail({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await cred.user!.updateDisplayName(name.trim());
    await _ensureProfile(cred.user!, name: name.trim(), phone: phone.trim());
  }

  Future<void> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    await _ensureProfile(cred.user!);
  }

  Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});
    final cred = kIsWeb ? await _auth.signInWithPopup(provider) : await _auth.signInWithProvider(provider);
    await _ensureProfile(cred.user!);
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  /// Creates users/{uid} on first login (Google users skip the register form).
  Future<void> _ensureProfile(User user, {String? name, String? phone}) async {
    final ref = _db.collection(Col.users).doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    final profile = UserProfile(
      uid: user.uid,
      name: name ?? user.displayName ?? '',
      email: user.email ?? '',
      phone: phone ?? user.phoneNumber ?? '',
    );
    await ref.set(profile.toCreateMap());
  }

  Future<void> updateProfile({required String uid, required String name, required String phone}) =>
      _db.collection(Col.users).doc(uid).update({'name': name.trim(), 'phone': phone.trim()});

  /// Human-readable messages for the UI
  static String friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'That email address is not valid.';
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'Email or password is incorrect.';
        case 'email-already-in-use':
          return 'An account already exists with this email. Try logging in.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a bit and try again.';
        case 'network-request-failed':
          return 'No internet connection.';
        case 'popup-closed-by-user':
        case 'web-context-canceled':
        case 'canceled':
          return 'Google sign-in was cancelled.';
        case 'account-exists-with-different-credential':
          return 'This email is already registered with a password. Log in with email instead.';
        default:
          return e.message ?? 'Login failed (${e.code}).';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}