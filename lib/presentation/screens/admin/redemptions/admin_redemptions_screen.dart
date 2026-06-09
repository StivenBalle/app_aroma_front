import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/routes/app_router.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';

class AdminRedemptionsScreen extends StatefulWidget {
  const AdminRedemptionsScreen({super.key});

  @override
  State<AdminRedemptionsScreen> createState() =>
      _AdminRedemptionsScreenState();
}

class _AdminRedemptionsScreenState extends State<AdminRedemptionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  // ── Verificación manual ────────────────────────────────────────────────────
  final _codeCtrl    = TextEditingController();
  bool  _verifying   = false;
  bool  _confirming  = false;
  Map<String, dynamic>? _verifiedData;
  String? _verifyError;

  // ── Historial ──────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _all      = [];
  List<Map<String, dynamic>> _pending  = [];
  List<Map<String, dynamic>> _used     = [];
  bool _loadingList = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadList());
  }

  @override
  void dispose() {
    _tab.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  // ── Cargar listado de canjes ───────────────────────────────────────────────
  Future<void> _loadList() async {
    setState(() => _loadingList = true);
    try {
      final api  = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.redemptions);
      final list = List<Map<String, dynamic>>.from(
          resp.data['data'] as List? ?? []);
      setState(() {
        _all     = list;
        _pending = list.where((r) => r['status'] == 'PENDING').toList();
        _used    = list.where((r) => r['status'] == 'USED').toList();
      });
    } catch (_) {}
    if (mounted) setState(() => _loadingList = false);
  }

  // ── Verificar código escrito ───────────────────────────────────────────────
  Future<void> _verify() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() {
      _verifying    = true;
      _verifyError  = null;
      _verifiedData = null;
    });
    try {
      final api  = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.verifyRedemption(code));
      setState(() => _verifiedData = resp.data['data'] as Map<String, dynamic>);
    } catch (e) {
      setState(() =>
          _verifyError = e.toString().replaceAll(RegExp(r'Exception:?\s*'), ''));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  // ── Marcar como usado ─────────────────────────────────────────────────────
  Future<void> _markUsed() async {
    if (_verifiedData == null) return;
    final code = _verifiedData!['code'] as String;
    setState(() => _confirming = true);
    try {
      final api  = context.read<ApiClient>();
      final resp = await api.patch(ApiEndpoints.useRedemption(code));
      final msg  = (resp.data['data']?['message'] ?? '¡Canje aplicado!') as String;
      if (!mounted) return;
      setState(() {
        _verifiedData = null;
        _codeCtrl.clear();
      });
      _loadList();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(msg)),
          ]),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              e.toString().replaceAll(RegExp(r'Exception:?\s*'), '')),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) =>
          context.go(AppRoutes.adminDashboard),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('VERIFICAR CANJE',
              style: GoogleFonts.bebasNeue(
                  fontSize: 22, letterSpacing: 2)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded),
            onPressed: () => context.go(AppRoutes.adminDashboard),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.gold),
              onPressed: _loadList,
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: TabBar(
              controller: _tab,
              indicatorColor: AppColors.gold,
              labelColor: AppColors.gold,
              unselectedLabelColor: AppColors.textHint,
              tabs: [
                _buildTab('Verificar', null, AppColors.gold),
                _buildTab('Pendientes', _pending.length, AppColors.warning),
                _buildTab('Usados', _used.length, AppColors.success),
              ],
            ),
          ),
        ),
        bottomNavigationBar:
            AdminBottomNav(current: -1, badge: admin.pendingCount),
        body: TabBarView(
          controller: _tab,
          children: [
            _buildVerifyTab(),
            _buildListTab(_pending, 'Sin canjes pendientes'),
            _buildListTab(_used, 'Sin canjes usados aún'),
          ],
        ),
      ),
    );
  }

  Tab _buildTab(String label, int? count, Color color) => Tab(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            if (count != null && count > 0) ...[
              const SizedBox(width: 6),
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
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ],
        ),
      );

  // ── Tab verificar código ───────────────────────────────────────────────────
  Widget _buildVerifyTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Instrucción
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.goldContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppColors.gold.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: AppColors.gold, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'El usuario muestra un código tipo ARO-XXXXXX. '
                    'Ingrésalo aquí para verificarlo y luego márcalo como usado.',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.espresso,
                        height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Campo de código
          const Text('Código de canje',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'[A-Za-z0-9\-]')),
                    UpperCaseTextFormatter(),
                  ],
                  style: GoogleFonts.sourceCodePro(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2),
                  decoration: InputDecoration(
                    hintText: 'ARO-XXXXXX',
                    hintStyle: GoogleFonts.sourceCodePro(
                        color: AppColors.textHint,
                        fontSize: 18,
                        letterSpacing: 2),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                          color: AppColors.gold, width: 1.5),
                    ),
                    prefixIcon: const Icon(
                        Icons.qr_code_rounded,
                        color: AppColors.textHint),
                  ),
                  onSubmitted: (_) => _verify(),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _verifying ? null : _verify,
                child: Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _verifying
                      ? const Center(
                          child: SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.search_rounded,
                          color: Colors.white, size: 24),
                ),
              ),
            ],
          ),

          // Error
          if (_verifyError != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.error.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.error, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_verifyError!,
                        style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                            height: 1.4)),
                  ),
                ],
              ),
            ),
          ],

          // Resultado verificado
          if (_verifiedData != null) ...[
            const SizedBox(height: 20),
            _VerifiedCodeCard(
              data: _verifiedData!,
              confirming: _confirming,
              onUse: _markUsed,
            ),
          ],
        ],
      ),
    );
  }

  // ── Tab listado ────────────────────────────────────────────────────────────
  Widget _buildListTab(List<Map<String, dynamic>> list, String emptyMsg) {
    if (_loadingList) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.redeem_outlined,
                size: 56, color: AppColors.textHint),
            const SizedBox(height: 12),
            Text(emptyMsg,
                style: const TextStyle(
                    color: AppColors.textHint, fontSize: 14)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: _loadList,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (_, i) => _RedemptionListCard(item: list[i]),
      ),
    );
  }
}

// ── Tarjeta de código verificado ─────────────────────────────────────────────
class _VerifiedCodeCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool confirming;
  final VoidCallback onUse;
  const _VerifiedCodeCard({
    required this.data,
    required this.confirming,
    required this.onUse,
  });

  @override
  Widget build(BuildContext context) {
    final user    = data['user'] as Map<String, dynamic>? ?? {};
    final expiry  = DateTime.tryParse(data['expiresAt'] as String? ?? '');
    final created = DateTime.tryParse(data['createdAt'] as String? ?? '');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: AppColors.success.withOpacity(0.4), width: 1.5),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 10,
              offset: Offset(0, 3))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Estado: VÁLIDO
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded,
                        color: AppColors.success, size: 14),
                    SizedBox(width: 5),
                    Text('CÓDIGO VÁLIDO',
                        style: TextStyle(
                            color: AppColors.success,
                            fontSize: 11,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Código
          Center(
            child: Text(
              data['code'] as String? ?? '',
              style: GoogleFonts.sourceCodePro(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  letterSpacing: 4),
            ),
          ),
          const SizedBox(height: 16),

          // Recompensa
          _Row(Icons.card_giftcard_rounded, 'Recompensa',
              data['rewardName'] as String? ?? ''),
          const SizedBox(height: 8),

          // Puntos
          _Row(Icons.star_rounded, 'Puntos canjeados',
              '${data['pointsCost']} puntos'),
          const SizedBox(height: 8),

          // Usuario
          _Row(Icons.person_outline_rounded, 'Usuario',
              '${user['name'] ?? '-'}  ·  ${user['email'] ?? ''}'),
          if ((user['phone'] as String?) != null &&
              (user['phone'] as String).isNotEmpty) ...[
            const SizedBox(height: 8),
            _Row(Icons.phone_outlined, 'Teléfono',
                user['phone'] as String),
          ],
          const SizedBox(height: 8),

          if (created != null)
            _Row(Icons.access_time_rounded, 'Generado',
                _fmt(created)),
          const SizedBox(height: 4),
          if (expiry != null)
            _Row(Icons.timer_outlined, 'Expira', _fmt(expiry)),

          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // Botón confirmar entrega
          SizedBox(
            width: double.infinity,
            height: 50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ElevatedButton.icon(
                onPressed: confirming ? null : onUse,
                icon: confirming
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.check_rounded,
                        color: Colors.white, size: 20),
                label: Text(
                  confirming ? 'Procesando…' : 'Confirmar entrega de beneficio',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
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
      ),
    );
  }

  Widget _Row(IconData icon, String label, String value) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.textHint),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textHint,
                  fontWeight: FontWeight.w600)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textPrimary)),
          ),
        ],
      );

  String _fmt(DateTime dt) {
    final months = ['ene','feb','mar','abr','may','jun',
                    'jul','ago','sep','oct','nov','dic'];
    return '${dt.day} ${months[dt.month-1]} ${dt.year}, '
        '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }
}

// ── Tarjeta en el listado ─────────────────────────────────────────────────────
class _RedemptionListCard extends StatelessWidget {
  final Map<String, dynamic> item;
  const _RedemptionListCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final user      = item['user']   as Map<String, dynamic>? ?? {};
    final status    = item['status'] as String? ?? 'PENDING';
    final isUsed    = status == 'USED';
    final isExpired = status == 'EXPIRED';

    Color statusColor = isUsed
        ? AppColors.success
        : isExpired
            ? AppColors.error
            : AppColors.warning;
    String statusLabel = isUsed
        ? 'Usado'
        : isExpired
            ? 'Expirado'
            : 'Pendiente';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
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
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isUsed
                  ? Icons.check_circle_rounded
                  : isExpired
                      ? Icons.cancel_rounded
                      : Icons.pending_rounded,
              color: statusColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['code'] as String? ?? '',
                  style: GoogleFonts.sourceCodePro(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      letterSpacing: 1.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item['rewardName'] ?? ''}  ·  ${user['name'] ?? ''}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
                if (isUsed && item['usedAt'] != null)
                  Text(
                    'Usado: ${_fmt(item['usedAt'] as String)}',
                    style: const TextStyle(
                        color: AppColors.textHint, fontSize: 11),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(statusLabel,
                style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  String _fmt(String raw) {
    try {
      final dt = DateTime.parse(raw);
      final months = ['ene','feb','mar','abr','may','jun',
                      'jul','ago','sep','oct','nov','dic'];
      return '${dt.day} ${months[dt.month-1]}, '
          '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
    } catch (_) { return raw; }
  }
}

// ── Formateador para poner el texto en mayúsculas automáticamente ─────────────
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
