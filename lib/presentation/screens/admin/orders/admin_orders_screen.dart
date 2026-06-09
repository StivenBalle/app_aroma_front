import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../domain/entities/order.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../providers/notifications_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';
import '../../../../core/utils/price_formatter.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final admin = context.read<AdminProvider>();
      final api   = context.read<ApiClient>();
      admin.loadAdminData(api);
      admin.markAllAdminNotifsRead();
      admin.startAdminPolling(api);
    });
  }

  @override
  void dispose() {
    context.read<AdminProvider>().stopAdminPolling();
    _tab.dispose();
    super.dispose();
  }

  Future<void> _refresh() =>
      context.read<AdminProvider>().loadAdminData(context.read<ApiClient>());

  List<Order> _filter(List<Order> orders) {
    if (_search.isEmpty) return orders;
    final q = _search.toLowerCase();
    return orders
        .where((o) =>
            o.id.toLowerCase().contains(q) ||
            o.items.any((i) => i.product.name.toLowerCase().contains(q)))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final new_ = _filter(admin.newOrders);
    final proc = _filter(admin.processingOrders);
    final ready = _filter(admin.readyOrders);
    final done = _filter(admin.deliveredOrders);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) => context.go(AppRoutes.adminDashboard),
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('PEDIDOS',
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 2)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.go(AppRoutes.adminDashboard),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: Column(
            children: [
              // ── Buscador ──────────────────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar por ID o producto…',
                    hintStyle: const TextStyle(
                        fontSize: 13, color: AppColors.textHint),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppColors.textHint, size: 20),
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              // ── Tabs ──────────────────────────────────────────────
              TabBar(
                controller: _tab,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: 12),
                tabs: [
                  _tab_(
                      'Nuevos', new_.length, AppColors.gold),
                  _tab_(
                      'Preparando', proc.length, AppColors.warning),
                  _tab_(
                      'Listos', ready.length, AppColors.mountainBlue),
                  _tab_(
                      'Entregados', done.length, AppColors.success),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AdminBottomNav(
          current: 1, badge: admin.pendingCount),
      body: admin.loading && !admin.dataLoaded
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold))
          : TabBarView(
              controller: _tab,
              children: [
                RefreshIndicator(
                  color: AppColors.gold,
                  onRefresh: _refresh,
                  child: _OrderList(orders: new_),
                ),
                RefreshIndicator(
                  color: AppColors.gold,
                  onRefresh: _refresh,
                  child: _OrderList(orders: proc),
                ),
                RefreshIndicator(
                  color: AppColors.gold,
                  onRefresh: _refresh,
                  child: _OrderList(orders: ready),
                ),
                RefreshIndicator(
                  color: AppColors.gold,
                  onRefresh: _refresh,
                  child: _OrderList(orders: done),
                ),
              ],
            ),
    )); // cierra PopScope
  }

  Tab _tab_(String label, int count, Color color) => Tab(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(fontSize: 11)),
              const SizedBox(width: 4),
              if (count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('$count',
                      style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      );
}

// ── Lista de pedidos ──────────────────────────────────────────────────────────
class _OrderList extends StatelessWidget {
  final List<Order> orders;
  const _OrderList({required this.orders});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined,
                size: 56, color: AppColors.textHint),
            const SizedBox(height: 12),
            Text('Sin pedidos aquí',
                style: GoogleFonts.poppins(color: AppColors.textHint)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (_, i) => _OrderAdminCard(order: orders[i]),
    );
  }
}

// ── Tarjeta de pedido admin ───────────────────────────────────────────────────
class _OrderAdminCard extends StatefulWidget {
  final Order order;
  const _OrderAdminCard({required this.order});

  @override
  State<_OrderAdminCard> createState() => _OrderAdminCardState();
}

class _OrderAdminCardState extends State<_OrderAdminCard> {
  bool _expanded  = false;
  bool _updating  = false;

  Color get _statusColor {
    switch (widget.order.status) {
      case OrderStatus.delivered:
        return AppColors.success;
      case OrderStatus.processing:
        return AppColors.warning;
      case OrderStatus.ready:
        return AppColors.mountainBlue;
      case OrderStatus.cancelled:
        return AppColors.error;
      default:
        return AppColors.gold;
    }
  }

  // Siguiente estado en el flujo
  OrderStatus? get _nextStatus {
    switch (widget.order.status) {
      case OrderStatus.pending:
        return OrderStatus.processing;
      case OrderStatus.processing:
        return OrderStatus.ready;
      case OrderStatus.ready:
        return OrderStatus.delivered;
      default:
        return null;
    }
  }

  String get _nextLabel {
    switch (widget.order.status) {
      case OrderStatus.pending:
        return 'Iniciar preparación';
      case OrderStatus.processing:
        return 'Marcar listo';
      case OrderStatus.ready:
        return 'Confirmar entrega';
      default:
        return '';
    }
  }

  Color get _nextColor {
    switch (widget.order.status) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.processing:
        return AppColors.mountainBlue;
      case OrderStatus.ready:
        return AppColors.success;
      default:
        return AppColors.gold;
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.read<AdminProvider>();
    final o = widget.order;
    final canAdvance = _nextStatus != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: o.status == OrderStatus.pending
            ? Border.all(color: AppColors.gold.withOpacity(0.5), width: 1.5)
            : null,
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          // ── Cabecera ──────────────────────────────────────────────
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Badge estado
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('#${o.id}',
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: _statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(o.statusLabel,
                            style: TextStyle(
                                color: _statusColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textHint,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded,
                          size: 12, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(_fmtDate(o.createdAt),
                          style: const TextStyle(
                              color: AppColors.textHint, fontSize: 11)),
                      const SizedBox(width: 12),
                      Icon(
                        o.deliveryType == 'Domicilio'
                            ? Icons.home_outlined
                            : Icons.storefront_outlined,
                        size: 12,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 4),
                      Text(o.deliveryType,
                          style: const TextStyle(
                              color: AppColors.textHint, fontSize: 11)),
                      const Spacer(),
                      Text(PriceFormatter.format(o.total),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppColors.textPrimary)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Detalle expandible ──────────────────────────────────
          if (_expanded) ...[
            const Divider(height: 1, indent: 14, endIndent: 14),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Dirección de entrega
                  if (o.deliveryAddress != null) ...[
                    _detailRow(Icons.location_on_outlined,
                        o.deliveryAddress!),
                    const SizedBox(height: 6),
                  ],
                  // Tiempo estimado
                  _detailRow(Icons.timer_outlined,
                      'Tiempo estimado: ${o.estimatedTime}'),
                  const SizedBox(height: 10),

                  // Items
                  ...o.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(top: 5),
                              decoration: BoxDecoration(
                                color: _statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.product.name} × ${item.quantity}  ·  ${item.selectedSize}',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  if (item.hasCustomization)
                                    Text(
                                      item.customizationSummary,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.gold),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              PriceFormatter.format(item.subtotal),
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )),

                  // Descuento y cupón
                  if (o.discount > 0) ...[
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                            'Cupón: ${o.couponCode ?? ""}',
                            style: const TextStyle(
                                color: AppColors.success,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                        Text(
                          '- ${PriceFormatter.format(o.discount)}',
                          style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                ],
              ),
            ),

            // ── Acciones ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                children: [
                  // Cancelar (solo si no es final)
                  if (o.status != OrderStatus.delivered &&
                      o.status != OrderStatus.cancelled)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _confirmCancel(context, admin),
                        child: Container(
                          height: 38,
                          decoration: BoxDecoration(
                            color:
                                AppColors.error.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: AppColors.error
                                    .withOpacity(0.3)),
                          ),
                          child: const Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.cancel_outlined,
                                  size: 15, color: AppColors.error),
                              SizedBox(width: 6),
                              Text('Cancelar',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.error,
                                      fontWeight:
                                          FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (canAdvance) const SizedBox(width: 8),

                  // Avanzar estado
                  if (canAdvance)
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: _updating ? null : () async {
                          final next = _nextStatus!;
                          final api  = context.read<ApiClient>();
                          setState(() => _updating = true);
                          final ok = await admin.updateOrderStatusApi(api, o.id, next);
                          if (!mounted) return;
                          setState(() => _updating = false);
                          if (ok) {
                            // Sincronizar estado local del usuario (misma sesión)
                            context.read<OrderProvider>().updateStatus(o.id, next);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Error al actualizar el estado'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        },
                        child: Container(
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              _nextColor,
                              _nextColor.withOpacity(0.8)
                            ]),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: _updating
                                ? const SizedBox(
                                    width: 18, height: 18,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : Text(_nextLabel,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 13, color: AppColors.textHint),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
          ),
        ],
      );

  void _confirmCancel(BuildContext context, AdminProvider admin) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancelar pedido',
            style:
                TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: Text(
            '¿Deseas cancelar el pedido #${widget.order.id}?',
            style: const TextStyle(
                color: AppColors.textSecondary, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('No',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              setState(() => _updating = true);
              final api = context.read<ApiClient>();
              final ok  = await admin.cancelOrderApi(api, widget.order.id);
              if (!mounted) return;
              setState(() => _updating = false);
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Error al cancelar el pedido'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Cancelar pedido'),
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime dt) {
    final months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    return '${dt.day} ${months[dt.month - 1]} · ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
