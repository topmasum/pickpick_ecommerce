import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

/// Sends the user on after a successful login / register.
///
/// Why this exists: the login page is usually opened with context.push (account
/// icon, review "Log in" button). go_router's automatic redirect does not see a
/// pushed page, so the user stayed stuck on the login page. This navigates
/// explicitly instead.
///
/// Goes to [from] (e.g. back to checkout or the product) if given,
/// otherwise admins -> /admin and customers -> home.
Future<void> goAfterLogin(BuildContext context, String? from) async {
  final auth = context.read<AuthProvider>();

  // Wait (max 8 s) until Firebase has the user AND their profile is loaded,
  // so we know whether they are an admin.
  final deadline = DateTime.now().add(const Duration(seconds: 8));
  while ((auth.loading || !auth.isLoggedIn) && DateTime.now().isBefore(deadline)) {
    await Future.delayed(const Duration(milliseconds: 100));
  }
  if (!context.mounted || !auth.isLoggedIn) return;

  final validFrom = from != null &&
      from.startsWith('/') &&
      !from.startsWith('/login') &&
      !from.startsWith('/register');
  context.go(validFrom ? from : (auth.isAdmin ? '/admin' : '/'));
}
