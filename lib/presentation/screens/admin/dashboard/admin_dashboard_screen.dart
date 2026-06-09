import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/rating_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';
import '../../../widgets/common/app_logo.dart';
import '../../../../core/utils/logout_helper.dart';
import '../../../../core/utils/price_formatter.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final api = context.read<ApiClient>();
      final admin = context.read<AdminProvider>();
      // Cargar datos y arrancar polling para recibir nuevos pedidos
      admin.loadAdminData(api);
      admin.startAdminPolling(api);
      // Cargar reseñas para el KPI de calificación
      context.read<RatingProvider>().loadAllFromApi(api);
    });
  }

  @override
  void dispose() {
    // Detener polling al salir del dashboard
    // (AdminOrdersScreen lo arranca de nuevo si el admin va allá)
    context.read<AdminProvider>().stopAdminPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const _AdminDrawer(),
      body: Column(
        children: [
          _AdminHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _KpiRow(),
                  const SizedBox(height: 24),
                  _SalesChart(),
                  const SizedBox(height: 24),
                  _RecentOrders(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Consumer<AdminProvider>(
        builder: (_, admin, __) =>
            AdminBottomNav(current: 0, badge: admin.pendingCount),
      ),
    );
  }
}

// ── Header ───────────────────────────────────────────────────────────────────
class _AdminHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = context.watch<AdminProvider>();
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D0B09), AppColors.espresso, Color(0xFF2C1A08)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Row(
            children: [
              // ── Botón de gestión (abre el drawer) ───────────────────
              Builder(
                  builder: (ctx) => GestureDetector(
                        onTap: () => Scaffold.of(ctx).openDrawer(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.espressoMedium,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.gold.withOpacity(0.4),
                                width: 1),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ShaderMask(
                                shaderCallback: (b) =>
                                    AppColors.goldGradient.createShader(b),
                                child: const Icon(Icons.tune_rounded,
                                    color: Colors.white, size: 20),
                              ),
                              const SizedBox(height: 2),
                              ShaderMask(
                                shaderCallback: (b) =>
                                    AppColors.goldGradient.createShader(b),
                                child: const Text('Gestión',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                      )), // cierra Builder
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (b) =>
                          AppColors.goldGradient.createShader(b),
                      child: Text('PANEL ADMIN',
                          style: GoogleFonts.bebasNeue(
                              fontSize: 20,
                              color: Colors.white,
                              letterSpacing: 2)),
                    ),
                    Text(auth.user?.name ?? 'Administrador',
                        style: TextStyle(
                            color: AppColors.goldLight.withOpacity(0.7),
                            fontSize: 12)),
                  ],
                ),
              ),
              // ── Campana de notificaciones ────────────────────────
              GestureDetector(
                onTap: () => _AdminNotifsSheet.show(context, admin),
                child: Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.espressoMedium,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.gold.withOpacity(0.3), width: 1),
                      ),
                      child: const Icon(Icons.notifications_outlined,
                          color: AppColors.goldLight, size: 20),
                    ),
                    if (admin.unreadAdminNotifs > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            gradient: AppColors.goldGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${admin.unreadAdminNotifs}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => showLogoutConfirm(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.espressoMedium,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.gold.withOpacity(0.3), width: 1),
                  ),
                  child: const Icon(Icons.logout_rounded,
                      color: AppColors.goldLight, size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── KPIs ─────────────────────────────────────────────────────────────────────
class _KpiRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final ratings = context.watch<RatingProvider>();
    final avgRating = ratings.all.isEmpty
        ? 0.0
        : ratings.all.fold(0.0, (s, r) => s + r.stars) / ratings.all.length;
    final kpis = [
      _KpiData(
          'Ventas Hoy', _fmt(admin.todaySales), Icons.attach_money_rounded),
      _KpiData('Activos ahora', '${admin.pendingCount}',
          Icons.receipt_long_outlined),
      _KpiData('Usuarios', '${admin.activeUsers}/${admin.totalUsers}',
          Icons.people_outline_rounded),
      _KpiData(
          'Calificación',
          avgRating == 0.0 ? 'N/A' : '${avgRating.toStringAsFixed(1)} ★',
          Icons.star_outline_rounded),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 100,
      ),
      itemCount: kpis.length,
      itemBuilder: (_, i) => _KpiCard(data: kpis[i]),
    );
  }

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

class _KpiData {
  final String label;
  final String value;
  final IconData icon;
  const _KpiData(this.label, this.value, this.icon);
}

class _KpiCard extends StatelessWidget {
  final _KpiData data;
  const _KpiCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(data.icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.value,
                  style: GoogleFonts.bebasNeue(
                      fontSize: 20,
                      color: AppColors.textPrimary,
                      letterSpacing: 1),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  data.label,
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textHint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Gráfico de ventas ────────────────────────────────────────────────────────
class _SalesChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final data = admin.monthlySales;
    final maxVal =
        data.map((m) => m['sales'] as double).reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ventas por Mes',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 20,
                      color: AppColors.textPrimary,
                      letterSpacing: 1)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  PriceFormatter.format(admin.annualSales),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: data.map((m) {
                final ratio = (m['sales'] as double) / maxVal;
                final isMax = (m['sales'] as double) == maxVal;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (isMax)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              PriceFormatter.format(m['sales'] as double),
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        Flexible(
                          child: FractionallySizedBox(
                            heightFactor: ratio.clamp(0.1, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: isMax
                                    ? AppColors.goldGradient
                                    : const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppColors.goldContainer,
                                          Color(0xFFDEB887),
                                        ],
                                      ),
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(m['month'] as String,
                            style: const TextStyle(
                                fontSize: 10, color: AppColors.textHint)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.trending_up_rounded,
                  color: AppColors.success, size: 16),
              const SizedBox(width: 6),
              Text(
                'Total anual: ${PriceFormatter.format(admin.annualSales)} · ${admin.annualOrders} pedidos',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtM(double v) => '${(v / 1000000).toStringAsFixed(2)}M';
}

// ── Drawer de gestión (abre desde la izquierda) ───────────────────────────────
class _AdminDrawer extends StatelessWidget {
  const _AdminDrawer();

  static const _items = [
    _DrawerItem('Promociones', Icons.local_offer_outlined,
        AppRoutes.adminPromos, 'Gestiona las promos activas'),
    _DrawerItem('Cupones', Icons.discount_outlined, AppRoutes.adminCoupons,
        'Crear y editar cupones'),
    _DrawerItem('Canjes (lealtad)', Icons.redeem_rounded,
        AppRoutes.adminRedemptions, 'Verificar y aplicar canjes'),
    _DrawerItem('Config. Puntos', Icons.star_half_rounded,
        AppRoutes.adminLoyaltyConfig, 'Puntos, cumpleaños y referidos'),
    _DrawerItem('Reseñas', Icons.star_outline_rounded, AppRoutes.adminRatings,
        'Ver todas las puntuaciones'),
    _DrawerItem('Log Contraseñas', Icons.lock_reset_rounded,
        AppRoutes.adminPasswordLog, 'Auditoría de cambios de clave'),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Drawer(
      backgroundColor: const Color(0xFF0D0B09),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Cabecera del drawer ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShaderMask(
                    shaderCallback: (b) =>
                        AppColors.goldGradient.createShader(b),
                    child: const Icon(Icons.tune_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 10),
                  Text('Gestión',
                      style: GoogleFonts.bebasNeue(
                          fontSize: 26, color: Colors.white, letterSpacing: 2)),
                  Text(auth.user?.name ?? 'Admin',
                      style: TextStyle(
                          color: AppColors.goldLight.withOpacity(0.6),
                          fontSize: 12)),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 8),

            // ── Items del menú ───────────────────────────────────────
            Expanded(
              child: ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                itemCount: _items.length,
                itemBuilder: (_, i) {
                  final item = _items[i];
                  return _DrawerTile(item: item);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem {
  final String label;
  final IconData icon;
  final String route;
  final String subtitle;
  const _DrawerItem(this.label, this.icon, this.route, this.subtitle);
}

class _DrawerTile extends StatelessWidget {
  final _DrawerItem item;
  const _DrawerTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: Colors.white.withOpacity(0.04),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(item.icon, color: Colors.white, size: 18),
        ),
        title: Text(item.label,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14)),
        subtitle: Text(item.subtitle,
            style:
                TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 11)),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: Colors.white24, size: 18),
        onTap: () {
          Navigator.of(context).pop(); // cerrar drawer
          context.push(item.route);
        },
      ),
    );
  }
}

// ── Pedidos recientes ────────────────────────────────────────────────────────
class _RecentOrders extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final recent = admin.allOrders.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Pedidos Recientes',
                style: GoogleFonts.bebasNeue(
                    fontSize: 20,
                    color: AppColors.textPrimary,
                    letterSpacing: 1)),
            GestureDetector(
              onTap: () => context.push(AppRoutes.adminOrders),
              child: const Text('Ver todos',
                  style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (recent.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28),
            alignment: Alignment.center,
            child: Column(
              children: const [
                Icon(Icons.receipt_long_outlined,
                    size: 36, color: AppColors.textHint),
                SizedBox(height: 8),
                Text('No hay pedidos recientes',
                    style: TextStyle(color: AppColors.textHint, fontSize: 13)),
              ],
            ),
          )
        else
          ...recent.map((o) => _MiniOrderTile(order: o)),
      ],
    );
  }
}

class _MiniOrderTile extends StatelessWidget {
  final dynamic order;
  const _MiniOrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final Color statusColor;
    final String statusLabel;
    switch (order.status.toString()) {
      case 'OrderStatus.delivered':
        statusColor = AppColors.success;
        statusLabel = 'Entregado';
        break;
      case 'OrderStatus.processing':
        statusColor = AppColors.warning;
        statusLabel = 'En proceso';
        break;
      default:
        statusColor = AppColors.gold;
        statusLabel = 'Pendiente';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 4, offset: Offset(0, 1))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.receipt_outlined, color: statusColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('#${order.id}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                Text('${order.items.length} producto(s)',
                    style: const TextStyle(
                        color: AppColors.textHint, fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(PriceFormatter.format(order.total),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(statusLabel,
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Hoja de notificaciones admin ──────────────────────────────────────────────
class _AdminNotifsSheet extends StatelessWidget {
  final AdminProvider admin;
  const _AdminNotifsSheet({required this.admin});

  static void show(BuildContext context, AdminProvider admin) {
    admin.markAllAdminNotifsRead();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AdminNotifsSheet(admin: admin),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifs = admin.adminNotifications;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ShaderMask(
                shaderCallback: (b) => AppColors.goldGradient.createShader(b),
                child: const Icon(Icons.notifications_rounded,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: 8),
              const Text('Notificaciones',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            ],
          ),
          const SizedBox(height: 14),
          if (notifs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text('Sin notificaciones',
                    style: TextStyle(color: AppColors.textHint)),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: notifs.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final n = notifs[i];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: AppColors.goldGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.receipt_outlined,
                          color: Colors.white, size: 18),
                    ),
                    title: Text(n.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.body,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        Text(_timeAgo(n.createdAt),
                            style: const TextStyle(
                                fontSize: 10, color: AppColors.textHint)),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Ahora mismo';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    return 'Hace ${diff.inDays} día${diff.inDays > 1 ? "s" : ""}';
  }
}

// ── (clase interna obsoleta eliminada) ───────────────────────────────────────
class _AdminBottomNavOld extends StatelessWidget {
  final int current;
  const _AdminBottomNavOld({required this.current});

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
              color: AppColors.shadow, blurRadius: 16, offset: Offset(0, -3))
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
              return GestureDetector(
                onTap: () {
                  if (!sel) context.go(item.$3);
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      sel
                          ? ShaderMask(
                              shaderCallback: (b) =>
                                  AppColors.goldGradient.createShader(b),
                              child:
                                  Icon(item.$1, color: Colors.white, size: 22),
                            )
                          : Icon(item.$1, color: AppColors.textHint, size: 22),
                      const SizedBox(height: 4),
                      Text(item.$2,
                          style: TextStyle(
                              fontSize: 10,
                              color: sel ? AppColors.gold : AppColors.textHint,
                              fontWeight:
                                  sel ? FontWeight.w700 : FontWeight.w400)),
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
