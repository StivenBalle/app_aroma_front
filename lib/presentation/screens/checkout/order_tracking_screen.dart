import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../domain/entities/order.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/custom_button.dart';

class OrderTrackingScreen extends StatefulWidget {
  final Order order;
  const OrderTrackingScreen({super.key, required this.order});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>();
    final order = orders.orders.firstWhere(
      (o) => o.id == widget.order.id,
      orElse: () => widget.order,
    );

    final steps = [
      _TrackStep(
        icon: Icons.receipt_long_rounded,
        label: 'Pedido recibido',
        sublabel: 'Procesando tu pedido',
        status: OrderStatus.pending,
      ),
      _TrackStep(
        icon: Icons.coffee_rounded,
        label: 'En preparación',
        sublabel: 'Preparando tu bebida',
        status: OrderStatus.processing,
      ),
      _TrackStep(
        icon: Icons.check_circle_outline_rounded,
        label: 'Listo',
        sublabel: order.deliveryType == 'Domicilio'
            ? 'Listo para envío'
            : 'Listo para recoger',
        status: OrderStatus.ready,
      ),
      _TrackStep(
        icon: order.deliveryType == 'Domicilio'
            ? Icons.home_rounded
            : Icons.storefront_rounded,
        label: 'Entregado',
        sublabel: '¡Disfruta tu café!',
        status: OrderStatus.delivered,
      ),
    ];

    final isCancelled = order.status == OrderStatus.cancelled;
    final currentIdx  = _statusIndex(order.status);
    final isDone      = order.status == OrderStatus.delivered;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Pedido ${order.id}',
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 1.5)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: isCancelled
            ? _CancelledView(order: order)
            : Column(
                children: [
                  // ── Tracker visual ──────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                            color: AppColors.shadow,
                            blurRadius: 10,
                            offset: Offset(0, 3))
                      ],
                    ),
                    child: Column(
                      children: List.generate(steps.length, (i) {
                        final step    = steps[i];
                        final isActive   = i == currentIdx;
                        final isDoneStep = i < currentIdx;
                        final isLast     = i == steps.length - 1;

                        return _StepTile(
                          step: step,
                          isActive: isActive,
                          isDone: isDoneStep || (isDone && i == steps.length - 1),
                          showConnector: !isLast,
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Info de entrega ─────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                            color: AppColors.shadow,
                            blurRadius: 6,
                            offset: Offset(0, 2))
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            gradient: AppColors.goldGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            order.deliveryType == 'Domicilio'
                                ? Icons.local_shipping_outlined
                                : Icons.storefront_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(order.deliveryType,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14)),
                              Text(
                                order.deliveryAddress ??
                                    'Pasa a recoger tu pedido',
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Icon(Icons.timer_outlined,
                                color: AppColors.gold, size: 16),
                            Text(order.estimatedTime,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.gold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),

                  // ── Mensaje de espera / botón volver ───────────────────
                  if (!isDone)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.goldContainer,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.gold.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          ShaderMask(
                            shaderCallback: (b) =>
                                AppColors.goldGradient.createShader(b),
                            child: const Icon(Icons.info_outline,
                                color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'El equipo de Aroma está preparando tu pedido. Te notificaremos cuando esté listo.',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.espresso,
                                  height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.goldGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () => context.go(AppRoutes.home),
                          icon: const Icon(Icons.home_rounded,
                              color: Colors.white, size: 18),
                          label: const Text('Volver al inicio',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
              ),
      ),
    );
  }

  int _statusIndex(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.processing:
        return 1;
      case OrderStatus.ready:
        return 2;
      case OrderStatus.delivered:
        return 3;
      default:
        return 0;
    }
  }
}

// ── Vista de pedido cancelado ─────────────────────────────────────────────────
class _CancelledView extends StatelessWidget {
  final Order order;
  const _CancelledView({required this.order});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 10,
                  offset: Offset(0, 3))
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.cancel_outlined,
                    color: AppColors.error, size: 38),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pedido cancelado',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.error),
              ),
              const SizedBox(height: 8),
              Text(
                'Tu pedido #${order.id.length >= 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase()} fue cancelado.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 6),
              const Text(
                'Si tienes dudas, comunícate con el local.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.textHint, fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: ElevatedButton.icon(
              onPressed: () => context.go(AppRoutes.home),
              icon: const Icon(Icons.home_rounded,
                  color: Colors.white, size: 18),
              label: const Text('Volver al inicio',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TrackStep {
  final IconData icon;
  final String label;
  final String sublabel;
  final OrderStatus status;
  const _TrackStep(
      {required this.icon,
      required this.label,
      required this.sublabel,
      required this.status});
}

class _StepTile extends StatelessWidget {
  final _TrackStep step;
  final bool isActive;
  final bool isDone;
  final bool showConnector;
  const _StepTile(
      {required this.step,
      required this.isActive,
      required this.isDone,
      required this.showConnector});

  @override
  Widget build(BuildContext context) {
    final color = isDone
        ? AppColors.success
        : isActive
            ? AppColors.gold
            : AppColors.divider;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Columna izquierda: círculo + línea
        Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: (isDone || isActive) ? AppColors.goldGradient : null,
                color: (isDone || isActive) ? null : AppColors.surfaceVariant,
                shape: BoxShape.circle,
                border: isActive
                    ? null
                    : Border.all(color: color, width: 1.5),
              ),
              child: Icon(
                isDone ? Icons.check_rounded : step.icon,
                color: (isDone || isActive) ? Colors.white : color,
                size: 20,
              ),
            ),
            if (showConnector)
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 2,
                height: 40,
                color: isDone ? AppColors.gold : AppColors.divider,
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(
                top: 8, bottom: showConnector ? 0 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.label,
                    style: TextStyle(
                        fontWeight: isActive || isDone
                            ? FontWeight.w700
                            : FontWeight.w400,
                        fontSize: 14,
                        color: isActive || isDone
                            ? AppColors.textPrimary
                            : AppColors.textHint)),
                const SizedBox(height: 2),
                Text(step.sublabel,
                    style: const TextStyle(
                        color: AppColors.textHint, fontSize: 12)),
                if (showConnector) const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
