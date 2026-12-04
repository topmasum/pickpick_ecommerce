import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/admin/admin_categories_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_products_screen.dart';
import '../screens/admin/admin_shell.dart';
import '../screens/admin/delivery_settings_screen.dart';
import '../screens/admin/product_from_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../widgets/placeholder_scree.dart';

/// Routes that need login. Guests can browse + use the cart without logging in.
const _loginRequired = ['/checkout', '/orders', '/profile', '/order-success', '/admin'];

GoRouter buildRouter(AuthProvider auth) => GoRouter(
  initialLocation: '/',
  refreshListenable: auth, // re-check redirects when login/role changes
  redirect: (context, state) {
    if (auth.loading) return null; // wait until Firebase restores the session

    final loc = state.matchedLocation;
    final onAuthPage = loc == '/login' || loc == '/register';

    if (_loginRequired.any(loc.startsWith) && !auth.isLoggedIn) {
      return '/login?from=${Uri.encodeComponent(state.uri.toString())}';
    }
    if (loc.startsWith('/admin') && !auth.isAdmin) return '/';
    if (onAuthPage && auth.isLoggedIn) {
      return state.uri.queryParameters['from'] ?? (auth.isAdmin ? '/admin' : '/');
    }
    return null;
  },
  routes: [
    // ---------- Customer ----------
    GoRoute(path: '/', builder: (_, _) => const PlaceholderScreen('Home')),
    GoRoute(
      path: '/category/:id',
      builder: (_, s) => PlaceholderScreen('Category ${s.pathParameters['id']}'),
    ),
    GoRoute(
      path: '/product/:id',
      builder: (_, s) => PlaceholderScreen('Product ${s.pathParameters['id']}'),
    ),
    GoRoute(path: '/cart', builder: (_, _) => const PlaceholderScreen('Cart')),
    GoRoute(path: '/checkout', builder: (_, _) => const PlaceholderScreen('Checkout')),
    GoRoute(
      path: '/order-success/:id',
      builder: (_, s) => PlaceholderScreen('Order ${s.pathParameters['id']} placed'),
    ),
    GoRoute(path: '/orders', builder: (_, _) => const PlaceholderScreen('My Orders')),
    GoRoute(path: '/profile', builder: (_, _) => const PlaceholderScreen('Profile')),

    // ---------- Auth ----------
    GoRoute(path: '/login', builder: (_, s) => LoginScreen(from: s.uri.queryParameters['from'])),
    GoRoute(path: '/register', builder: (_, s) => RegisterScreen(from: s.uri.queryParameters['from'])),

    // ---------- Admin (admin role only), all inside the sidebar layout ----------
    ShellRoute(
      builder: (_, s, child) => AdminShell(currentPath: s.uri.path, child: child),
      routes: [
        GoRoute(path: '/admin', builder: (_, _) => const AdminDashboardScreen()),
        GoRoute(path: '/admin/products', builder: (_, _) => const AdminProductsScreen()),
        GoRoute(path: '/admin/products/new', builder: (_, _) => const ProductFormScreen()),
        GoRoute(
          path: '/admin/products/:id/edit',
          builder: (_, s) => ProductFormScreen(productId: s.pathParameters['id']),
        ),
        GoRoute(path: '/admin/categories', builder: (_, _) => const AdminCategoriesScreen()),
        GoRoute(path: '/admin/orders', builder: (_, _) => const PlaceholderScreen('Orders')),
        GoRoute(
          path: '/admin/orders/:id',
          builder: (_, s) => PlaceholderScreen('Order ${s.pathParameters['id']}'),
        ),
        GoRoute(path: '/admin/settings', builder: (_, _) => const DeliverySettingsScreen()),
      ],
    ),
  ],
);