import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/routes/app_router.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';

class AdminCouponsScreen extends StatefulWidget {
  const AdminCouponsScreen({super.key});

  @override
  State<AdminCouponsScreen> createState() => _AdminCouponsScreenState();
}

class _AdminCouponsScreenState extends State<AdminCouponsScreen> {
  List<Map<String, dynamic>> _coupons = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.adminCoupons);
      setState(() {
        _coupons = List<Map<String, dynamic>>.from(resp.data['data'] as List);
        _loading = false;
      });
    } catch (_) {
      setState(() { _error = 'Error al cargar cupones'; _loading = false; });
    }
  }

  Future<void> _delete(String id, String code) async {
    try {
      final api = context.read<ApiClient>();
      await api.delete('${ApiEndpoints.adminCoupons}/$id');
      setState(() => _coupons.removeWhere((c) => c['id'] == id));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cupón $code eliminado'), backgroundColor: AppColors.error));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('CUPONES (${_coupons.length})',
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 2)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.go(AppRoutes.adminDashboard),
        ),
        actions: [
          IconButton(
            icon: ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
            ),
            onPressed: _load,
          ),
          IconButton(
            icon: ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.add_circle_outline, color: Colors.white, size: 26),
            ),
            onPressed: () => _showCouponSheet(context),
          ),
        ],
      ),
      bottomNavigationBar: AdminBottomNav(current: 0, badge: admin.pendingCount),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.error)))
              : _coupons.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.local_offer_outlined, size: 56, color: AppColors.textHint),
                          SizedBox(height: 12),
                          Text('Sin cupones creados',
                              style: TextStyle(color: AppColors.textHint, fontSize: 15)),
                        ],
                      ))
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _coupons.length,
                      itemBuilder: (_, i) => _CouponCard(
                        coupon: _coupons[i],
                        onDelete: () => _delete(_coupons[i]['id'] as String,
                            _coupons[i]['code'] as String? ?? ''),
                        onEdit: () => _showCouponSheet(context, coupon: _coupons[i]),
                        onToggle: () => _toggleActive(_coupons[i]),
                      ),
                    ),
    );
  }

  Future<void> _toggleActive(Map<String, dynamic> coupon) async {
    try {
      final api = context.read<ApiClient>();
      final newState = !(coupon['isActive'] as bool? ?? true);
      await api.patch('${ApiEndpoints.adminCoupons}/${coupon['id']}',
          data: {'isActive': newState});
      setState(() => coupon['isActive'] = newState);
    } catch (_) {}
  }

  void _showCouponSheet(BuildContext context, {Map<String, dynamic>? coupon}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CouponFormSheet(
        coupon: coupon,
        onSaved: (_) => _load(),
      ),
    );
  }
}

// ── Tarjeta de cupón ──────────────────────────────────────────────────────────
class _CouponCard extends StatelessWidget {
  final Map<String, dynamic> coupon;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  const _CouponCard({required this.coupon, required this.onDelete,
      required this.onEdit, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final isActive = coupon['isActive'] as bool? ?? true;
    final code = coupon['code']?.toString() ?? '-';
    final discount = (coupon['discountPercent'] as num?)?.toDouble() ?? 0;
    final usageCount = (coupon['usageCount'] as num?)?.toInt() ?? 0;
    final usageLimit = coupon['usageLimit'];
    final validUntil = coupon['validUntil'] as String?;
    DateTime? until;
    try { if (validUntil != null) until = DateTime.parse(validUntil); } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: isActive
            ? Border.all(color: AppColors.gold.withOpacity(0.4), width: 1.5)
            : Border.all(color: AppColors.divider),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: isActive ? AppColors.goldGradient : null,
              color: isActive ? null : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '-${discount.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.textHint,
                  fontWeight: FontWeight.w800, fontSize: 14),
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
                    Text(code,
                        style: GoogleFonts.sourceCodePro(
                            fontWeight: FontWeight.w700, fontSize: 15,
                            color: AppColors.textPrimary)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.success.withOpacity(0.12)
                            : AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(isActive ? 'Activo' : 'Inactivo',
                          style: TextStyle(
                              fontSize: 10, fontWeight: FontWeight.w700,
                              color: isActive ? AppColors.success : AppColors.error)),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Usos: $usageCount${usageLimit != null ? " / $usageLimit" : " (ilimitado)"}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                if (until != null)
                  Text('Válido hasta: ${until.day}/${until.month}/${until.year}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _iconBtn(
                icon: isActive ? Icons.check_circle_outline : Icons.cancel_outlined,
                color: isActive ? AppColors.success : AppColors.textHint,
                onTap: onToggle,
              ),
              const SizedBox(height: 4),
              _iconBtn(icon: Icons.edit_outlined, color: AppColors.mountainBlue, onTap: onEdit),
              const SizedBox(height: 4),
              _iconBtn(icon: Icons.delete_outline_rounded, color: AppColors.error, onTap: onDelete),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconBtn({required IconData icon, required Color color, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
              color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(7)),
          child: Icon(icon, size: 15, color: color),
        ),
      );
}

// ── Formulario crear/editar cupón ─────────────────────────────────────────────
class _CouponFormSheet extends StatefulWidget {
  final Map<String, dynamic>? coupon;
  final void Function(Map<String, dynamic>) onSaved;
  const _CouponFormSheet({this.coupon, required this.onSaved});

  @override
  State<_CouponFormSheet> createState() => _CouponFormSheetState();
}

class _CouponFormSheetState extends State<_CouponFormSheet> {
  final _codeCtrl = TextEditingController();
  final _discCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();
  DateTime? _validUntil;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.coupon != null) {
      final c = widget.coupon!;
      _codeCtrl.text = c['code']?.toString() ?? '';
      _discCtrl.text = (c['discountPercent'] as num?)?.toString() ?? '';
      _limitCtrl.text = c['usageLimit']?.toString() ?? '';
      try {
        if (c['validUntil'] != null) _validUntil = DateTime.parse(c['validUntil'] as String);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _discCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    final discount = double.tryParse(_discCtrl.text.trim());
    final isEdit = widget.coupon != null;

    if (!isEdit && code.isEmpty) {
      setState(() => _error = 'Ingresa el código del cupón');
      return;
    }
    if (discount == null || discount < 1 || discount > 100) {
      setState(() => _error = 'El descuento debe ser entre 1 y 100');
      return;
    }

    setState(() { _saving = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final body = <String, dynamic>{
        if (!isEdit) 'code': code,
        'discountPercent': discount,
        if (_limitCtrl.text.trim().isNotEmpty)
          'usageLimit': int.tryParse(_limitCtrl.text.trim()),
        if (_validUntil != null) 'validUntil': _validUntil!.toIso8601String(),
      };

      if (isEdit) {
        await api.patch('${ApiEndpoints.adminCoupons}/${widget.coupon!['id']}', data: body);
      } else {
        await api.post(ApiEndpoints.adminCoupons, data: body);
      }
      widget.onSaved({});
      if (mounted) Navigator.of(context).pop();
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? 'Error al guardar';
      setState(() => _error = msg is List ? msg.first : msg.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.coupon != null;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(child: Container(width: 40, height: 4,
                decoration: BoxDecoration(
                    color: AppColors.divider, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text(isEdit ? 'Editar Cupón' : 'Nuevo Cupón',
                style: GoogleFonts.bebasNeue(
                    fontSize: 24, color: AppColors.textPrimary, letterSpacing: 1.5)),
            const SizedBox(height: 20),
            if (!isEdit)
              TextFormField(
                controller: _codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Código del cupón',
                  hintText: 'Ej: CAFE10',
                  prefixIcon: Icon(Icons.label_outline_rounded, size: 20),
                ),
              ),
            if (!isEdit) const SizedBox(height: 12),
            TextFormField(
              controller: _discCtrl,
              keyboardType: TextInputType.number,
              maxLength: 3,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: const InputDecoration(
                labelText: 'Descuento (%)',
                hintText: 'Ej: 10',
                suffixText: '%',
                counterText: '',
              ),
              onChanged: (v) {
                final n = int.tryParse(v);
                if (n != null && n > 100) {
                  _discCtrl.text = '100';
                  _discCtrl.selection = const TextSelection.collapsed(offset: 3);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _limitCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Límite de usos (opcional)',
                hintText: 'Dejar vacío = sin límite',
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ShaderMask(
                shaderCallback: (b) => AppColors.goldGradient.createShader(b),
                child: const Icon(Icons.calendar_today_outlined, color: Colors.white, size: 20),
              ),
              title: Text(
                _validUntil == null
                    ? 'Fecha de expiración (opcional)'
                    : 'Expira: ${_validUntil!.day}/${_validUntil!.month}/${_validUntil!.year}',
                style: const TextStyle(fontSize: 13),
              ),
              trailing: _validUntil != null
                  ? GestureDetector(
                      onTap: () => setState(() => _validUntil = null),
                      child: const Icon(Icons.close, size: 18, color: AppColors.textHint))
                  : null,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _validUntil ?? DateTime.now().add(const Duration(days: 30)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 730)),
                );
                if (picked != null) setState(() => _validUntil = picked);
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 12)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(14)),
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(isEdit ? 'Guardar cambios' : 'Crear Cupón',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
