import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/screens/splash/splash_screen.dart';
import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/register_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/product/product_detail_screen.dart';
import '../../presentation/screens/cart/cart_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/screens/history/order_history_screen.dart';
import '../../presentation/screens/branches/branches_screen.dart';
import '../../presentation/screens/about/about_screen.dart';
import '../../presentation/screens/terms/terms_screen.dart';
import '../../presentation/screens/favorites/favorites_screen.dart';
import '../../presentation/screens/notifications/notifications_screen.dart';
import '../../presentation/screens/admin/dashboard/admin_dashboard_screen.dart';
import '../../presentation/screens/admin/orders/admin_orders_screen.dart';
import '../../presentation/screens/admin/users/admin_users_screen.dart';
import '../../presentation/screens/admin/products/admin_products_screen.dart';
import '../../presentation/screens/admin/ratings/admin_ratings_screen.dart';
import '../../presentation/screens/admin/password_log/admin_password_log_screen.dart';
import '../../presentation/screens/admin/promos/admin_promos_screen.dart';
import '../../presentation/screens/admin/coupons/admin_coupons_screen.dart';
import '../../presentation/screens/admin/redemptions/admin_redemptions_screen.dart';
import '../../presentation/screens/admin/loyalty_config/admin_loyalty_config_screen.dart';
import '../../presentation/screens/auth/forgot_password_screen.dart';
import '../../presentation/screens/onboarding/onboarding_screen.dart';
import '../../presentation/screens/checkout/checkout_screen.dart';
import '../../presentation/screens/checkout/order_confirmation_screen.dart';
import '../../presentation/screens/checkout/order_tracking_screen.dart';
import '../../presentation/screens/loyalty/loyalty_screen.dart';
import '../../presentation/screens/profile/addresses_screen.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/order.dart';

class AppRoutes {
  // ── Usuario ──────────────────────────────────────────────────────────────
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String productDetail = '/product-detail';
  static const String cart = '/cart';
  static const String profile = '/profile';
  static const String orderHistory = '/order-history';
  static const String branches = '/branches';
  static const String about = '/about';
  static const String terms = '/terms';
  static const String favorites = '/favorites';
  static const String notifications = '/notifications';

  static const String checkout = '/checkout';
  static const String orderConfirmation = '/order-confirmation';
  static const String orderTracking = '/order-tracking';
  static const String loyalty = '/loyalty';
  static const String addresses = '/addresses';

  // ── Admin ────────────────────────────────────────────────────────────────
  static const String adminDashboard = '/admin';
  static const String adminOrders = '/admin/orders';
  static const String adminUsers = '/admin/users';
  static const String adminProducts = '/admin/products';
  static const String adminRatings = '/admin/ratings';
  static const String adminPasswordLog = '/admin/password-log';
  static const String adminPromos = '/admin/promos';
  static const String adminCoupons      = '/admin/coupons';
  static const String adminRedemptions   = '/admin/redemptions';
  static const String adminLoyaltyConfig = '/admin/loyalty-config';
  static const String onboarding        = '/onboarding';

  // ── Auth extra ────────────────────────────────────────────────────────────
  static const String forgotPassword = '/forgot-password';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    // ── Splash / Auth ──────────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.splash,
      builder: (_, __) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (_, s) => _fade(s, const LoginScreen()),
    ),
    GoRoute(
      path: AppRoutes.register,
      pageBuilder: (_, s) => _slide(s, const RegisterScreen()),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      pageBuilder: (_, s) => _slide(s, const ForgotPasswordScreen()),
    ),

    // ── Usuario ────────────────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (_, s) => _fade(s, const HomeScreen()),
    ),
    GoRoute(
      path: AppRoutes.productDetail,
      pageBuilder: (_, s) =>
          _slide(s, ProductDetailScreen(product: s.extra as Product)),
    ),
    GoRoute(
      path: AppRoutes.cart,
      pageBuilder: (_, s) => _slide(s, const CartScreen()),
    ),
    GoRoute(
      path: AppRoutes.profile,
      pageBuilder: (_, s) => _slide(s, const ProfileScreen()),
    ),
    GoRoute(
      path: AppRoutes.orderHistory,
      pageBuilder: (_, s) => _slide(s, const OrderHistoryScreen()),
    ),
    GoRoute(
      path: AppRoutes.branches,
      pageBuilder: (_, s) => _slide(s, const BranchesScreen()),
    ),
    GoRoute(
      path: AppRoutes.about,
      pageBuilder: (_, s) => _slide(s, const AboutScreen()),
    ),
    GoRoute(
      path: AppRoutes.terms,
      pageBuilder: (_, s) => _slide(s, const TermsScreen()),
    ),
    GoRoute(
      path: AppRoutes.favorites,
      pageBuilder: (_, s) => _slide(s, const FavoritesScreen()),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      pageBuilder: (_, s) => _slide(s, const NotificationsScreen()),
    ),
    GoRoute(
      path: AppRoutes.checkout,
      pageBuilder: (_, s) => _slide(s, const CheckoutScreen()),
    ),
    GoRoute(
      path: AppRoutes.orderConfirmation,
      pageBuilder: (_, s) => _fade(s, OrderConfirmationScreen(order: s.extra as Order)),
    ),
    GoRoute(
      path: AppRoutes.orderTracking,
      pageBuilder: (_, s) => _slide(s, OrderTrackingScreen(order: s.extra as Order)),
    ),
    GoRoute(
      path: AppRoutes.loyalty,
      pageBuilder: (_, s) => _slide(s, const LoyaltyScreen()),
    ),
    GoRoute(
      path: AppRoutes.addresses,
      pageBuilder: (_, s) => _slide(s, const AddressesScreen()),
    ),

    // ── Admin ──────────────────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.adminDashboard,
      pageBuilder: (_, s) => _fade(s, const AdminDashboardScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminOrders,
      pageBuilder: (_, s) => _slide(s, const AdminOrdersScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminUsers,
      pageBuilder: (_, s) => _slide(s, const AdminUsersScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminProducts,
      pageBuilder: (_, s) => _slide(s, const AdminProductsScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminRatings,
      pageBuilder: (_, s) => _slide(s, const AdminRatingsScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminPasswordLog,
      pageBuilder: (_, s) => _slide(s, const AdminPasswordLogScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminPromos,
      pageBuilder: (_, s) => _slide(s, const AdminPromosScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminCoupons,
      pageBuilder: (_, s) => _slide(s, const AdminCouponsScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminRedemptions,
      pageBuilder: (_, s) => _slide(s, const AdminRedemptionsScreen()),
    ),
    GoRoute(
      path: AppRoutes.adminLoyaltyConfig,
      pageBuilder: (_, s) => _slide(s, const AdminLoyaltyConfigScreen()),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      pageBuilder: (_, s) => _fade(s, const OnboardingScreen()),
    ),
  ],
);

CustomTransitionPage _fade(GoRouterState s, Widget child) =>
    CustomTransitionPage(
      key: s.pageKey,
      child: child,
      transitionsBuilder: (_, a, __, c) =>
          FadeTransition(opacity: a, child: c),
    );

CustomTransitionPage _slide(GoRouterState s, Widget child) =>
    CustomTransitionPage(
      key: s.pageKey,
      child: child,
      transitionsBuilder: (_, a, __, c) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeInOut)),
        child: c,
      ),
    );
