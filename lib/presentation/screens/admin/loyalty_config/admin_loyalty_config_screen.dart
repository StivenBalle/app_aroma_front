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

class AdminLoyaltyConfigScreen extends StatefulWidget {
  const AdminLoyaltyConfigScreen({super.key});

  @override
  State<AdminLoyaltyConfigScreen> createState() =>
      _AdminLoyaltyConfigScreenState();
}

class _AdminLoyaltyConfigScreenState
    extends State<AdminLoyaltyConfigScreen> {
  final _pointsCtrl   = TextEditingController();
  final _bdayCtrl     = TextEditingController();
  final _referralCtrl = TextEditingController();

  bool _loading = true;
  bool _saving  = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _pointsCtrl.dispose();
    _bdayCtrl.dispose();
    _referralCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api  = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.loyaltyConfig);
      final data = resp.data['data'] as Map<String, dynamic>;
      _pointsCtrl.text   = '${data['pointsPerCop'] ?? 10}';
      _bdayCtrl.text     = '${data['birthdayDiscountPercent'] ?? 20}';
      _referralCtrl.text = '${data['referralBonusPoints'] ?? 50}';
    } catch (_) {
      _pointsCtrl.text   = '10';
      _bdayCtrl.text     = '20';
      _referralCtrl.text = '50';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final pts     = int.tryParse(_pointsCtrl.text);
    final bday    = int.tryParse(_bdayCtrl.text);
    final referral = int.tryParse(_referralCtrl.text);

    if (pts == null || pts < 1) {
      setState(() => _error = 'Puntos por COP debe ser mayor a 0');
      return;
    }
    if (bday == null || bday < 1 || bday > 100) {
      setState(() => _error = 'El descuento de cumpleaños debe ser entre 1 y 100%');
      return;
    }
    if (referral == null || referral < 0) {
      setState(() => _error = 'Los puntos de referido deben ser 0 o más');
      return;
    }

    setState(() { _saving = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      await api.patch(ApiEndpoints.loyaltyConfigUpdate, data: {
        'pointsPerCop':            pts,
        'birthdayDiscountPercent': bday,
        'referralBonusPoints':     referral,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text('Configuración guardada'),
          ]),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      setState(() =>
          _error = e.toString().replaceAll(RegExp(r'Exception:?\s*'), ''));
    } finally {
      if (mounted) setState(() => _saving = false);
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
          title: Text('CONFIG. PUNTOS',
              style: GoogleFonts.bebasNeue(
                  fontSize: 22, letterSpacing: 2)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded),
            onPressed: () => context.go(AppRoutes.adminDashboard),
          ),
        ),
        bottomNavigationBar:
            AdminBottomNav(current: -1, badge: admin.pendingCount),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(
                    color: AppColors.gold))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Descripción
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.goldContainer,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.gold.withOpacity(0.3)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.settings_outlined,
                              color: AppColors.gold, size: 18),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Configura cómo funcionan los puntos de lealtad, '
                              'los descuentos de cumpleaños y los bonos por referidos.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.espresso,
                                  height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── 1. Puntos por COP ─────────────────────────────
                    _SectionCard(
                      icon: Icons.star_rounded,
                      title: 'Puntos por compra',
                      description:
                          '1 punto por cada X pesos COP gastados. '
                          'Actualmente: 1 pto = \$${_pointsCtrl.text} COP',
                      child: _NumberField(
                        controller: _pointsCtrl,
                        label: 'COP para ganar 1 punto',
                        hint: '10',
                        min: 1,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── 2. Descuento de cumpleaños ────────────────────
                    _SectionCard(
                      icon: Icons.cake_rounded,
                      title: 'Descuento de cumpleaños',
                      description:
                          'El usuario recibirá este % de descuento el día '
                          'de su cumpleaños al hacer un pedido.',
                      child: _NumberField(
                        controller: _bdayCtrl,
                        label: 'Porcentaje de descuento (%)',
                        hint: '20',
                        min: 1,
                        max: 100,
                        suffix: '%',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── 3. Puntos de referido ─────────────────────────
                    _SectionCard(
                      icon: Icons.people_alt_outlined,
                      title: 'Bono por referidos',
                      description:
                          'Cuando alguien se registra usando el código '
                          'de otro usuario, AMBOS reciben esta cantidad de puntos.',
                      child: _NumberField(
                        controller: _referralCtrl,
                        label: 'Puntos para cada uno',
                        hint: '50',
                        min: 0,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Error
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.error, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(_error!,
                                  style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 13)),
                            ),
                          ]),
                        ),
                      ),

                    // Guardar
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
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 20, height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2))
                              : const Text('Guardar configuración',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }
}

// ── Tarjeta de sección ─────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Widget child;
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 15)),
          ]),
          const SizedBox(height: 8),
          Text(description,
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.5)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

// ── Campo numérico ─────────────────────────────────────────────────────────────
class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final int min;
  final int? max;
  final String? suffix;
  final ValueChanged<String>? onChanged;

  const _NumberField({
    required this.controller,
    required this.label,
    required this.hint,
    this.min = 0,
    this.max,
    this.suffix,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (v) {
        if (max != null) {
          final n = int.tryParse(v);
          if (n != null && n > max!) {
            controller.text = '$max';
            controller.selection =
                TextSelection.collapsed(offset: '$max'.length);
          }
        }
        onChanged?.call(v);
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        filled: true,
        fillColor: AppColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.gold, width: 1.5),
        ),
      ),
    );
  }
}
