import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../../domain/entities/order.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/rating_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/coffee_image.dart';
import '../../../core/utils/price_formatter.dart';
import '../../widgets/common/rating_bottom_sheet.dart';
import '../../widgets/common/thank_you_dialog.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    // Refrescar al abrir
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().fetchOrders();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final orders   = provider.orders;

    final active    = orders
        .where((o) =>
            o.status == OrderStatus.pending ||
            o.status == OrderStatus.processing ||
            o.status == OrderStatus.ready)
        .toList();
    final delivered = orders
        .where((o) => o.status == OrderStatus.delivered)
        .toList();
    final cancelled = orders
        .where((o) => o.status == OrderStatus.cancelled)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.orderDetails,
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 1.5)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          // Botón de actualizar con estado de carga
          if (provider.loading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: AppColors.gold, strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppColors.gold),
              tooltip: 'Actualizar',
              onPressed: () => context.read<OrderProvider>().fetchOrders(),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tab,
            indicatorColor: AppColors.gold,
            labelColor: AppColors.gold,
            unselectedLabelColor: AppColors.textHint,
            labelStyle: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 12),
            unselectedLabelStyle: const TextStyle(fontSize: 12),
            tabs: [
              _buildTab('Activos', active.length, AppColors.gold),
              _buildTab('Historial', delivered.length, AppColors.success),
              _buildTab('Cancelados', cancelled.length, AppColors.error),
            ],
          ),
        ),
      ),
      body: orders.isEmpty && !provider.loading
          ? const _EmptyState()
          : TabBarView(
              controller: _tab,
              children: [
                _OrderList(orders: active,    emptyLabel: 'No tienes pedidos activos'),
                _OrderList(orders: delivered, emptyLabel: 'No tienes pedidos entregados'),
                _OrderList(orders: cancelled, emptyLabel: 'No tienes pedidos cancelados'),
              ],
            ),
    );
  }

  Tab _buildTab(String label, int count, Color color) => Tab(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                      color: color, fontSize: 10, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      );
}

// ── Lista de pedidos por tab ───────────────────────────────────────────────────
class _OrderList extends StatelessWidget {
  final List<Order> orders;
  final String emptyLabel;
  const _OrderList({required this.orders, required this.emptyLabel});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_outlined,
                size: 56, color: AppColors.textHint),
            const SizedBox(height: 12),
            Text(emptyLabel,
                style: const TextStyle(
                    color: AppColors.textHint, fontSize: 14)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: orders.length,
      itemBuilder: (_, i) => _OrderCard(order: orders[i]),
    );
  }
}

// ── Estado vacío global (sin ningún pedido aún) ───────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.textHint),
          SizedBox(height: 12),
          Text('Sin pedidos aún',
              style: TextStyle(color: AppColors.textHint, fontSize: 15)),
        ],
      ),
    );
  }
}

// ── Tarjeta de pedido ─────────────────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  Color get _statusColor {
    switch (order.status) {
      case OrderStatus.delivered:  return AppColors.success;
      case OrderStatus.processing: return AppColors.warning;
      case OrderStatus.ready:      return AppColors.gold;
      case OrderStatus.pending:    return AppColors.textHint;
      case OrderStatus.cancelled:  return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDelivered = order.status == OrderStatus.delivered;
    final isActive    = order.status == OrderStatus.pending ||
        order.status == OrderStatus.processing ||
        order.status == OrderStatus.ready;
    final isCancelled = order.status == OrderStatus.cancelled;

    final hasDiscount = order.discount > 0 && order.couponCode != null;
    // Subtotal antes del descuento
    final subtotal = order.total + order.discount;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: isCancelled
            ? Border.all(color: AppColors.error.withOpacity(0.25))
            : isActive
                ? Border.all(color: AppColors.gold.withOpacity(0.3))
                : null,
        boxShadow: const [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Encabezado ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pedido #${order.id.length >= 8 ? order.id.substring(0, 8).toUpperCase() : order.id.toUpperCase()}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(order.statusLabel,
                          style: TextStyle(
                              color: _statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 12, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Text(_formatDate(order.createdAt),
                        style: const TextStyle(
                            color: AppColors.textHint, fontSize: 11)),
                    const SizedBox(width: 8),
                    Icon(
                      order.deliveryType == 'Domicilio'
                          ? Icons.home_outlined
                          : Icons.storefront_outlined,
                      size: 12, color: AppColors.textHint,
                    ),
                    const SizedBox(width: 4),
                    Text(order.deliveryType,
                        style: const TextStyle(
                            color: AppColors.textHint, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            child: Divider(height: 1),
          ),

          // ── Items ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: order.items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    CoffeeImage(
                      url: item.product.imageUrl,
                      width: 46,
                      height: 46,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.product.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(
                            '${item.selectedSize} × ${item.quantity}'
                            '${item.hasCustomization ? "  ·  ${item.customizationSummary}" : ""}',
                            style: const TextStyle(
                                color: AppColors.textHint, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Text(PriceFormatter.format(item.subtotal),
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              )).toList(),
            ),
          ),

          // ── Resumen de precios ─────────────────────────────────────
          Container(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                // Subtotal (solo si hay descuento)
                if (hasDiscount) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                      Text(PriceFormatter.format(subtotal),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Cupón aplicado
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.success.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.local_offer_rounded,
                                    size: 10, color: AppColors.success),
                                const SizedBox(width: 4),
                                Text(order.couponCode!,
                                    style: const TextStyle(
                                        color: AppColors.success,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text('Descuento',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.success)),
                        ],
                      ),
                      Text(
                        '- ${PriceFormatter.format(order.discount)}',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.success,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(height: 1),
                  ),
                ],

                // Total final
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    Text(PriceFormatter.format(order.total),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppColors.primary)),
                  ],
                ),

                // Puntos ganados
                if (order.pointsEarned > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (b) =>
                            AppColors.goldGradient.createShader(b),
                        child: const Icon(Icons.star_rounded,
                            size: 13, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Text('+${order.pointsEarned} puntos ganados',
                          style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // ── Acciones ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Row(
              children: [
                // Rastrear (activo)
                if (isActive)
                  Expanded(
                    child: _ActionBtn(
                      label: 'Rastrear',
                      icon: Icons.local_shipping_outlined,
                      onTap: () => context.push(
                          AppRoutes.orderTracking, extra: order),
                    ),
                  ),

                // Ver detalle (cancelado)
                if (isCancelled) ...[
                  Expanded(
                    child: _ActionBtn(
                      label: 'Ver detalle',
                      icon: Icons.info_outline_rounded,
                      onTap: () => context.push(
                          AppRoutes.orderTracking, extra: order),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                // Calificar (entregado)
                if (isDelivered) ...[
                  Expanded(child: _RateOrderBtn(order: order)),
                  const SizedBox(width: 8),
                ],

                // Repetir pedido
                if (isDelivered || isCancelled)
                  Expanded(
                    child: _ActionBtn(
                      label: 'Repetir pedido',
                      icon: Icons.refresh_rounded,
                      filled: true,
                      onTap: () => _repeatOrder(context),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _repeatOrder(BuildContext context) {
    final cart = context.read<CartProvider>();
    for (final item in order.items) {
      for (var i = 0; i < item.quantity; i++) {
        cart.addItem(item.product, item.selectedSize);
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Productos agregados al carrito'),
        backgroundColor: AppColors.espresso,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'Ver carrito',
          textColor: AppColors.goldLight,
          onPressed: () => context.push(AppRoutes.cart),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// ── Botón de acción ───────────────────────────────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          gradient: filled ? AppColors.goldGradient : null,
          color: filled ? null : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
          border: filled ? null : Border.all(color: AppColors.divider),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 15,
                color: filled ? Colors.white : AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: filled ? Colors.white : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

// ── Botón calificar ───────────────────────────────────────────────────────────
class _RateOrderBtn extends StatelessWidget {
  final Order order;
  const _RateOrderBtn({required this.order});

  @override
  Widget build(BuildContext context) {
    final ratings      = context.watch<RatingProvider>();
    final user         = context.watch<AuthProvider>().user;
    final firstProduct = order.items.first.product;
    final alreadyRated =
        user != null && ratings.hasRated(firstProduct.id, user.id);

    return GestureDetector(
      onTap: alreadyRated
          ? null
          : () async {
              final result =
                  await RatingBottomSheet.show(context, firstProduct);
              if (result == true && context.mounted) {
                final uid = context.read<AuthProvider>().user?.id ?? '';
                final rs  = context
                    .read<RatingProvider>()
                    .forProduct(firstProduct.id);
                final match = rs.where((r) => r.userId == uid);
                if (match.isNotEmpty) {
                  await ThankYouDialog.show(context, match.first.stars);
                }
              }
            },
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: alreadyRated
              ? AppColors.goldContainer
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: alreadyRated
                  ? AppColors.gold.withOpacity(0.4)
                  : AppColors.divider),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              alreadyRated
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              size: 15,
              color: alreadyRated ? AppColors.gold : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              alreadyRated ? 'Calificado' : 'Calificar',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: alreadyRated
                      ? AppColors.goldDark
                      : AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
