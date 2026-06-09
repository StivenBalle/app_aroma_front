import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../domain/entities/user.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final admin = context.read<AdminProvider>();
      if (!admin.dataLoaded) {
        final api = context.read<ApiClient>();
        admin.loadAdminData(api);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) => context.go(AppRoutes.adminDashboard),
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('USUARIOS (${admin.totalUsers})',
            style: GoogleFonts.bebasNeue(
                fontSize: 22, letterSpacing: 2)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.go(AppRoutes.adminDashboard),
        ),
      ),
      bottomNavigationBar: AdminBottomNav(
          current: 2, badge: admin.pendingCount),
      body: Column(
        children: [
          _StatsRow(admin: admin),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: admin.users.length,
              itemBuilder: (_, i) =>
                  _UserCard(user: admin.users[i], admin: admin),
            ),
          ),
        ],
      ),
    )); // cierra PopScope
  }
}

class _StatsRow extends StatelessWidget {
  final AdminProvider admin;
  const _StatsRow({required this.admin});

  @override
  Widget build(BuildContext context) {
    final blocked  = admin.users.where((u) => u.isBlocked).length;
    final admins   = admin.users.where((u) => u.isAdmin).length;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.espresso, AppColors.espressoMedium]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Stat('Total', '${admin.totalUsers}', Colors.white),
          _vDivider(),
          _Stat('Admins', '$admins', AppColors.mountainBlue),
          _vDivider(),
          _Stat('Activos', '${admin.activeUsers}', AppColors.success),
          _vDivider(),
          _Stat('Bloqueados', '$blocked', AppColors.error),
        ],
      ),
    );
  }

  Widget _vDivider() =>
      Container(width: 1, height: 32, color: Colors.white12);
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: GoogleFonts.bebasNeue(
                fontSize: 22, color: color, letterSpacing: 1)),
        Text(label,
            style: const TextStyle(
                color: Colors.white60, fontSize: 11)),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  final User user;
  final AdminProvider admin;
  const _UserCard({required this.user, required this.admin});

  @override
  Widget build(BuildContext context) {
    final isBlocked = user.isBlocked;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: isBlocked
            ? Border.all(color: AppColors.error.withOpacity(0.3), width: 1)
            : null,
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isBlocked
                  ? AppColors.error.withOpacity(0.12)
                  : AppColors.goldContainer,
              border: Border.all(
                  color: isBlocked
                      ? AppColors.error.withOpacity(0.4)
                      : AppColors.gold.withOpacity(0.4),
                  width: 1.5),
            ),
            child: Center(
              child: Text(
                user.name.substring(0, 1).toUpperCase(),
                style: GoogleFonts.bebasNeue(
                    fontSize: 22,
                    color: isBlocked ? AppColors.error : AppColors.gold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(user.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                          overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 6),
                    // Badge de rol
                    if (user.isAdmin)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.mountainBlue.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Admin',
                            style: TextStyle(
                                color: AppColors.mountainBlue,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ),
                    if (isBlocked) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Bloqueado',
                            style: TextStyle(
                                color: AppColors.error,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(user.email,
                    style: const TextStyle(
                        color: AppColors.textHint, fontSize: 12)),
                if (user.phone != null)
                  Text(user.phone!,
                      style: const TextStyle(
                          color: AppColors.textHint, fontSize: 11)),
                if (user.loyaltyPoints > 0) ...[
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.star_rounded,
                        size: 12, color: AppColors.gold),
                    const SizedBox(width: 3),
                    Text('${user.loyaltyPoints} pts',
                        style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ]),
                ],
              ],
            ),
          ),
          // Acciones
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded,
                color: AppColors.textHint, size: 20),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            onSelected: (val) async {
              if (val == 'block') await _toggleBlock(context, admin);
              if (val == 'role') _confirmRoleChange(context);
              if (val == 'delete') _confirmDelete(context);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'block',
                child: Row(
                  children: [
                    Icon(
                        isBlocked
                            ? Icons.lock_open_outlined
                            : Icons.block_outlined,
                        size: 18,
                        color: isBlocked
                            ? AppColors.success
                            : AppColors.warning),
                    const SizedBox(width: 10),
                    Text(isBlocked ? 'Desbloquear' : 'Bloquear'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'role',
                child: Row(
                  children: [
                    Icon(
                      user.isAdmin
                          ? Icons.person_outline_rounded
                          : Icons.admin_panel_settings_outlined,
                      size: 18,
                      color: AppColors.mountainBlue,
                    ),
                    const SizedBox(width: 10),
                    Text(user.isAdmin
                        ? 'Quitar admin'
                        : 'Hacer admin'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: const Row(
                  children: [
                    Icon(Icons.delete_outline_rounded,
                        size: 18, color: AppColors.error),
                    SizedBox(width: 10),
                    Text('Eliminar',
                        style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmRoleChange(BuildContext context) {
    // Validar que no sea el único admin
    if (user.isAdmin) {
      final adminCount = admin.users.where((u) => u.isAdmin).length;
      if (adminCount <= 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'No puedes quitar el rol de admin al único administrador.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
        return;
      }
    }

    final newRole = user.isAdmin ? 'usuario' : 'administrador';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cambiar rol',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: Text(
            '¿Deseas cambiar el rol de "${user.name}" a $newRole?',
            style: const TextStyle(
                color: AppColors.textSecondary, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final api = context.read<ApiClient>();
                await api.patch('/users/${user.id}/toggle-role');
                admin.toggleUserRole(user.id);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Error al cambiar el rol'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mountainBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('Cambiar a $newRole'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleBlock(BuildContext context, AdminProvider admin) async {
    final newStatus = user.isBlocked ? 'ACTIVE' : 'BLOCKED';
    try {
      final api = context.read<ApiClient>();
      await api.patch('/users/${user.id}/status', data: {'status': newStatus});
      admin.toggleUserBlock(user.id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al cambiar el estado del usuario'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar usuario',
            style:
                TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: Text(
            '¿Deseas eliminar a "${user.name}"? Esta acción no se puede deshacer.',
            style: const TextStyle(
                color: AppColors.textSecondary, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              admin.deleteUser(user.id);
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}
