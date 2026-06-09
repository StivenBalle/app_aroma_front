import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/network/api_client.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/cart_repository.dart';
import 'data/repositories/product_repository.dart';
import 'data/repositories/order_repository.dart';
import 'data/repositories/onboarding_repository.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/cart_provider.dart';
import 'presentation/providers/product_provider.dart';
import 'presentation/providers/order_provider.dart';
import 'presentation/providers/favorites_provider.dart';
import 'presentation/providers/notifications_provider.dart';
import 'presentation/providers/loyalty_provider.dart';
import 'presentation/providers/rating_provider.dart';
import 'presentation/providers/google_auth_provider.dart';
import 'presentation/providers/admin/admin_provider.dart';
import 'presentation/providers/address_provider.dart';

/// Clave global para mostrar SnackBars desde fuera del árbol de widgets.
final GlobalKey<ScaffoldMessengerState> rootMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class AromaApp extends StatefulWidget {
  const AromaApp({super.key});

  @override
  State<AromaApp> createState() => _AromaAppState();
}

class _AromaAppState extends State<AromaApp> {
  late final ApiClient              _apiClient;
  late final AuthProvider           _authProvider;
  late final NotificationsProvider  _notifsProvider;
  late final FavoritesProvider      _favsProvider;
  late final CartProvider           _cartProvider;

  @override
  void initState() {
    super.initState();
    _apiClient      = ApiClient();
    _authProvider   = AuthProvider(AuthRepository(_apiClient));
    _notifsProvider = NotificationsProvider();
    _favsProvider   = FavoritesProvider();
    _cartProvider   = CartProvider(CartRepository());

    // Cuando la cuenta es bloqueada: limpiar datos, cerrar sesión y redirigir
    _apiClient.onAccountBlocked = (message) async {
      await _notifsProvider.clear();
      await _favsProvider.clear();
      _cartProvider.clear();
      await _authProvider.logout();
      rootMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      appRouter.go('/login');
    };
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ── Repositorios ─────────────────────────────────────────────────────
        Provider<ApiClient>(create: (_) => _apiClient),

        // ── Auth ─────────────────────────────────────────────────────────────
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _authProvider,
        ),

        // ── Productos ─────────────────────────────────────────────────────────
        ChangeNotifierProvider(
          create: (_) => ProductProvider(ProductRepository(_apiClient)),
        ),

        // ── Carrito (instancia ya creada, se limpia en logout) ───────────
        ChangeNotifierProvider<CartProvider>(
          create: (_) => _cartProvider,
        ),

        // ── Pedidos ───────────────────────────────────────────────────────────
        ChangeNotifierProvider(
          create: (_) => OrderProvider(OrderRepository(_apiClient)),
        ),

        // ── Puntos / Loyalty (local por ahora) ────────────────────────────
        ChangeNotifierProvider(create: (_) => LoyaltyProvider()),

        // ── Favoritos (por usuario, instancia ya creada) ──────────────────
        ChangeNotifierProvider<FavoritesProvider>(
            create: (_) => _favsProvider),

        // ── Notificaciones (por usuario, instancia ya creada) ─────────────
        ChangeNotifierProvider<NotificationsProvider>(
            create: (_) => _notifsProvider),

        // ── Reseñas ───────────────────────────────────────────────────────
        ChangeNotifierProvider(create: (_) => RatingProvider()),

        // ── Google Auth ───────────────────────────────────────────────────
        ChangeNotifierProvider(create: (_) => GoogleAuthProvider()),

        // ── Direcciones del usuario (sincronizadas con User.addresses) ───
        ChangeNotifierProxyProvider<AuthProvider, AddressProvider>(
          create: (ctx) => AddressProvider(
            _apiClient,
            ctx.read<AuthProvider>(),
          ),
          update: (ctx, auth, prev) =>
              prev ?? AddressProvider(_apiClient, auth),
        ),

        // ── Admin (local para panel) ──────────────────────────────────────
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp.router(
        title: 'Aroma de la Serranía',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: appRouter,
        scaffoldMessengerKey: rootMessengerKey,
      ),
    );
  }
}
