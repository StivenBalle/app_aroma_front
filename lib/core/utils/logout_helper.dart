import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../routes/app_router.dart';
import '../../presentation/providers/auth_provider.dart';
import '../../presentation/providers/cart_provider.dart';
import '../../presentation/providers/favorites_provider.dart';
import '../../presentation/providers/notifications_provider.dart';
import '../../presentation/providers/order_provider.dart';

/// Limpia todo el estado del usuario y cierra sesión.
Future<void> performLogout(BuildContext context) async {
  // 1. Detener polling de pedidos
  context.read<OrderProvider>().stopPolling();
  // 2. Limpiar datos de usuario (notificaciones + favoritos + carrito)
  await context.read<NotificationsProvider>().clear();
  await context.read<FavoritesProvider>().clear();
  context.read<CartProvider>().clear();
  // 3. Logout en auth (borra el token JWT)
  await context.read<AuthProvider>().logout();
}

Future<void> showLogoutConfirm(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        '¿Cerrar sesión?',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
      ),
      content: const Text(
        '¿Estás seguro de que deseas cerrar tu sesión?',
        style: TextStyle(color: AppColors.textSecondary, height: 1.5),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Cerrar sesión'),
        ),
      ],
    ),
  );

  if (confirmed == true && context.mounted) {
    await performLogout(context);
    if (context.mounted) context.go(AppRoutes.login);
  }
}
