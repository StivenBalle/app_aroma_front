import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';

class AdminBottomNav extends StatelessWidget {
  final int current;
  /// Badge numérico sobre el ícono de Pedidos (pedidos activos)
  final int badge;

  const AdminBottomNav({
    super.key,
    required this.current,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.dashboard_outlined, 'Dashboard', AppRoutes.adminDashboard),
      (Icons.receipt_long_outlined, 'Pedidos', AppRoutes.adminOrders),
      (Icons.people_outline, 'Usuarios', AppRoutes.adminUsers),
      (Icons.coffee_outlined, 'Productos', AppRoutes.adminProducts),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 16,
              offset: Offset(0, -3))
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final item = items[i];
              final sel = i == current;
              final showBadge = i == 1 && badge > 0; // índice 1 = Pedidos

              return GestureDetector(
                onTap: () {
                  if (!sel) context.go(item.$3);
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          sel
                              ? ShaderMask(
                                  shaderCallback: (b) =>
                                      AppColors.goldGradient.createShader(b),
                                  child: Icon(item.$1,
                                      color: Colors.white, size: 22),
                                )
                              : Icon(item.$1,
                                  color: AppColors.textHint, size: 22),
                          if (showBadge)
                            Positioned(
                              right: -6,
                              top: -4,
                              child: Container(
                                constraints: const BoxConstraints(
                                    minWidth: 16, minHeight: 16),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4),
                                decoration: const BoxDecoration(
                                  gradient: AppColors.goldGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    badge > 99 ? '99+' : '$badge',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 10,
                          color:
                              sel ? AppColors.gold : AppColors.textHint,
                          fontWeight:
                              sel ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
