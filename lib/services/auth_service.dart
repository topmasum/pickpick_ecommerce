import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import '../core/constants.dart';
import '../models/user_profile.dart';

/// Email/password + Google login.
/// Google: popup on the website; on Android the phone's own Google account picker
/// (google_sign_in). The old browser-tab flow on Android showed a
/// "missing initial state" page because the browser isolates storage.
class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  /// "Web client" OAuth ID from google-services.json (client_type 3).
  /// Android needs it to get an ID token that Firebase accepts.
  static const _webClientId = '158741641387-l9ftk4s2aerjvab4h23mq8u9eavhfhev.apps.googleusercontent.com';
  static Future<void>? _googleInit;
  Future<void> _initGoogle() =>
      _googleInit ??= GoogleSignIn.instance.initialize(serverClientId: _webClientId);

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
    if (kIsWeb) {
      final provider = GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});
      final cred = await _auth.signInWithPopup(provider);
      await _ensureProfile(cred.user!);
      return;
    }
    // Android: native account picker -> ID token -> Firebase
    await _initGoogle();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) throw Exception('Google did not return a sign-in token. Please try again.');
    final cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
    await _ensureProfile(cred.user!);
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() async {
    if (!kIsWeb) {
      // forget the chosen Google account so the picker shows again next time
      try {
        await _initGoogle();
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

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
    if (e is GoogleSignInException) {
      if (e.code == GoogleSignInExceptionCode.canceled) return 'Google sign-in was cancelled.';
      return 'Google sign-in failed (${e.code.name}). Please try again.';
    }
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