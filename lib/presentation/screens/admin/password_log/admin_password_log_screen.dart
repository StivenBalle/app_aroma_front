import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/routes/app_router.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';

class AdminPasswordLogScreen extends StatefulWidget {
  const AdminPasswordLogScreen({super.key});

  @override
  State<AdminPasswordLogScreen> createState() => _AdminPasswordLogScreenState();
}

class _AdminPasswordLogScreenState extends State<AdminPasswordLogScreen> {
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.passwordChanges);
      final data = resp.data['data'] ?? resp.data;
      setState(() {
        _logs = List<Map<String, dynamic>>.from(data as List);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error al cargar el historial: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('CAMBIOS DE CONTRASEÑA',
            style: GoogleFonts.bebasNeue(fontSize: 20, letterSpacing: 2)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.go(AppRoutes.adminDashboard),
        ),
        actions: [
          IconButton(
            icon: ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 22),
            ),
            onPressed: _loadLogs,
          ),
        ],
      ),
      bottomNavigationBar: AdminBottomNav(current: 0, badge: context.watch<AdminProvider>().pendingCount),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline,
                          color: AppColors.error, size: 40),
                      const SizedBox(height: 8),
                      Text(_error!,
                          style: const TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadLogs,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                )
              : _logs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.lock_clock_outlined,
                              size: 56, color: AppColors.textHint),
                          SizedBox(height: 12),
                          Text('No hay registros de cambios de contraseña',
                              style: TextStyle(
                                  color: AppColors.textHint, fontSize: 14)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _logs.length,
                      itemBuilder: (_, i) => _PasswordLogCard(log: _logs[i]),
                    ),
    );
  }
}

// ── Tarjeta individual de cambio de contraseña ────────────────────────────────
class _PasswordLogCard extends StatelessWidget {
  final Map<String, dynamic> log;
  const _PasswordLogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final changedAt = DateTime.tryParse(log['changedAt'] as String? ?? '') ??
        DateTime.now();
    final method = log['method'] as String? ?? 'reset';
    final isReset = method == 'reset';
    final name = log['userName'] as String? ?? '-';
    final email = log['userEmail'] as String? ?? '-';

    final months = ['ene','feb','mar','abr','may','jun',
                    'jul','ago','sep','oct','nov','dic'];
    final dateStr =
        '${changedAt.day} ${months[changedAt.month - 1]} ${changedAt.year}';
    final timeStr =
        '${changedAt.hour.toString().padLeft(2, '0')}:'
        '${changedAt.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isReset
                ? AppColors.warning.withOpacity(0.3)
                : AppColors.mountainBlue.withOpacity(0.3)),
        boxShadow: const [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: isReset
                  ? const LinearGradient(
                      colors: [Color(0xFFF59E0B), Color(0xFFD97706)])
                  : const LinearGradient(
                      colors: [AppColors.mountainBlue, Color(0xFF1E40AF)]),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isReset ? Icons.lock_reset_rounded : Icons.lock_person_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(email,
                    style: const TextStyle(
                        color: AppColors.textHint, fontSize: 12),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 11, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Text(dateStr,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11)),
                  const SizedBox(width: 10),
                  const Icon(Icons.access_time_rounded,
                      size: 11, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Text(timeStr,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11)),
                ]),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isReset
                  ? const Color(0xFFFEF3C7)
                  : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: isReset
                      ? const Color(0xFFF59E0B)
                      : AppColors.mountainBlue,
                  width: 1),
            ),
            child: Text(
              isReset ? 'Recuperación' : 'Manual',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isReset
                      ? const Color(0xFFD97706)
                      : AppColors.mountainBlue),
            ),
          ),
        ],
      ),
    );
  }
}
