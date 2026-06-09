class ApiEndpoints {
  // ── URL base ──────────────────────────────────────────────────────────────
  // Android emulator     → 10.0.2.2
  // iOS simulator        → localhost
  // Dispositivo físico   → IP de tu máquina en la red (ej: 192.168.1.10)
  static const String _host =
      '10.173.51.243'; // IP de la máquina en el router WiFi
  static const int _port = 3000;
  static const String baseUrl = 'http://$_host:$_port/api/v1';

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String me = '/auth/me';

  // ── Usuarios ──────────────────────────────────────────────────────────────
  static const String usersMe = '/users/me';

  // ── Productos ─────────────────────────────────────────────────────────────
  static const String products = '/products';
  static const String popular = '/products/popular';

  // ── Pedidos ───────────────────────────────────────────────────────────────
  static const String orders = '/orders';
  static const String myOrders = '/orders/my';
  static String orderStatus(String id) => '/orders/$id/status';

  // ── Calificaciones ────────────────────────────────────────────────────────
  static const String ratings = '/ratings';
  static String productRatings(String id) => '/ratings/product/$id';

  // ── Puntos y recompensas ──────────────────────────────────────────────────
  static const String myPoints           = '/loyalty/my-points';
  static const String rewards            = '/loyalty/rewards';
  static const String redeem             = '/loyalty/redeem';
  static const String redemptions        = '/loyalty/redemptions';
  static const String loyaltyConfig      = '/loyalty/config';
  static const String loyaltyConfigUpdate = '/loyalty/config';
  static const String myReferral         = '/users/me/referral';
  static const String birthdayCoupon     = '/users/me/birthday-coupon';
  static String verifyRedemption(String code) => '/loyalty/verify/$code';
  static String useRedemption(String code)    => '/loyalty/use/$code';

  // ── Sucursales ────────────────────────────────────────────────────────────
  static const String branches = '/branches';

  // ── Cupones ───────────────────────────────────────────────────────────────
  static String validateCoupon(String code) => '/coupons/validate/$code';

  // ── Promos ────────────────────────────────────────────────────────────────
  static const String promos = '/promos';

  // ── Recuperación de contraseña ────────────────────────────────────────────
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String passwordChanges = '/auth/password-changes';

  // ── Subida de imágenes ────────────────────────────────────────────────────
  static const String uploadProductImage = '/products/upload-image';

  // ── Cambio de contraseña (usuario autenticado) ────────────────────────────
  static const String changePassword = '/users/me/password';

  // ── Admin: productos con stock e isActive ─────────────────────────────────
  static const String adminProducts = '/products/admin/all';
  static String toggleActive(String id) => '/products/$id/toggle-active';
  static String updateStock(String id) => '/products/$id/stock';

  // ── Admin: promos ─────────────────────────────────────────────────────────
  static const String adminPromos = '/promos/admin/all';

  // ── Admin: cupones ────────────────────────────────────────────────────────
  static const String adminCoupons = '/coupons';

  // ── Admin: todos los pedidos ──────────────────────────────────────────────
  static const String adminOrders = '/orders';

  // ── Admin: todos los usuarios ─────────────────────────────────────────────
  static const String adminUsers = '/users';

  // ── Avatar de usuario ─────────────────────────────────────────────────────
  static const String uploadAvatar = '/users/me/avatar';
}
