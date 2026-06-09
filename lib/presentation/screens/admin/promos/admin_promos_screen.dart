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
import '../../../../core/utils/price_formatter.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';
import '../../../../domain/entities/product.dart';

class AdminPromosScreen extends StatefulWidget {
  const AdminPromosScreen({super.key});

  @override
  State<AdminPromosScreen> createState() => _AdminPromosScreenState();
}

class _AdminPromosScreenState extends State<AdminPromosScreen> {
  List<Map<String, dynamic>> _promos = [];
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
      final resp = await api.get(ApiEndpoints.adminPromos);
      setState(() {
        _promos = List<Map<String, dynamic>>.from(resp.data['data'] as List);
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = 'Error al cargar promociones'; _loading = false; });
    }
  }

  Future<void> _delete(String id, String name) async {
    try {
      final api = context.read<ApiClient>();
      await api.delete('${ApiEndpoints.promos}/$id');
      setState(() => _promos.removeWhere((p) => p['id'] == id));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Promo de $name eliminada'), backgroundColor: AppColors.error));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al eliminar'), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('PROMOCIONES',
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
            onPressed: () => _showPromoSheet(context),
          ),
        ],
      ),
      bottomNavigationBar: AdminBottomNav(current: 0, badge: admin.pendingCount),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.error)))
              : _promos.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.local_offer_outlined, size: 56, color: AppColors.textHint),
                          SizedBox(height: 12),
                          Text('Sin promociones creadas',
                              style: TextStyle(color: AppColors.textHint, fontSize: 15)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _promos.length,
                      itemBuilder: (_, i) => _PromoCard(
                        promo: _promos[i],
                        onDelete: () {
                          final name = (_promos[i]['product'] as Map?)?.containsKey('name') == true
                              ? _promos[i]['product']['name']
                              : '';
                          _delete(_promos[i]['id'], name.toString());
                        },
                        onEdit: () => _showPromoSheet(context, promo: _promos[i]),
                        onToggle: () => _toggleActive(_promos[i]),
                      ),
                    ),
    );
  }

  Future<void> _toggleActive(Map<String, dynamic> promo) async {
    try {
      final api = context.read<ApiClient>();
      final newState = !(promo['isActive'] as bool? ?? true);
      await api.patch('${ApiEndpoints.promos}/${promo['id']}',
          data: {'isActive': newState});
      setState(() => promo['isActive'] = newState);
    } catch (_) {}
  }

  void _showPromoSheet(BuildContext context, {Map<String, dynamic>? promo}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PromoFormSheet(
        promo: promo,
        onSaved: (_) => _load(),
      ),
    );
  }
}

// ── Tarjeta de promo ──────────────────────────────────────────────────────────
class _PromoCard extends StatelessWidget {
  final Map<String, dynamic> promo;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  const _PromoCard({required this.promo, required this.onDelete,
      required this.onEdit, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final product = promo['product'] as Map<String, dynamic>? ?? {};
    final isActive = promo['isActive'] as bool? ?? true;
    final discount = (promo['discountPercent'] as num?)?.toDouble() ?? 0;
    final price = (product['price'] as num?)?.toDouble() ?? 0;
    final discounted = price * (1 - discount / 100);
    final validUntil = promo['validUntil'] as String? ?? '';
    DateTime? until;
    try { until = DateTime.parse(validUntil); } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: isActive ? Border.all(color: AppColors.gold.withOpacity(0.4), width: 1.5) : null,
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: isActive ? AppColors.goldGradient : null,
              color: isActive ? null : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text('-${discount.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: isActive ? Colors.white : AppColors.textHint,
                    fontWeight: FontWeight.w800, fontSize: 13)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product['name']?.toString() ?? '-',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Row(children: [
                  Text(PriceFormatter.format(price),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint,
                          decoration: TextDecoration.lineThrough)),
                  const SizedBox(width: 6),
                  Text(PriceFormatter.format(discounted),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.gold, fontWeight: FontWeight.w700)),
                ]),
                if (promo['tag'] != null)
                  Text(promo['tag'].toString(),
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                if (until != null)
                  Text('Válida hasta: ${until.day}/${until.month}/${until.year}',
                      style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _iconBtn(
                icon: isActive ? Icons.visibility_outlined : Icons.visibility_off_outlined,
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
          decoration: BoxDecoration(color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(7)),
          child: Icon(icon, size: 15, color: color),
        ),
      );
}

// ── Formulario crear/editar promo ─────────────────────────────────────────────
class _PromoFormSheet extends StatefulWidget {
  final Map<String, dynamic>? promo;
  final void Function(Map<String, dynamic>) onSaved;
  const _PromoFormSheet({this.promo, required this.onSaved});

  @override
  State<_PromoFormSheet> createState() => _PromoFormSheetState();
}

class _PromoFormSheetState extends State<_PromoFormSheet> {
  final _discCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  Product? _selectedProduct;
  DateTime _validUntil = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.promo != null) {
      final p = widget.promo!;
      _discCtrl.text = (p['discountPercent'] as num?)?.toString() ?? '';
      _tagCtrl.text  = p['tag']?.toString() ?? '';
      try { _validUntil = DateTime.parse(p['validUntil'] as String); } catch (_) {}
    }
    // Asegurar que la lista de productos esté cargada para el spinner
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final adminProds = context.read<AdminProvider>().products;
      if (adminProds.isEmpty) {
        context.read<ProductProvider>().loadProducts();
      }
    });
  }

  @override
  void dispose() {
    _discCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final discount = double.tryParse(_discCtrl.text.trim());
    if (discount == null || discount < 1 || discount > 100) {
      setState(() => _error = 'Descuento debe ser entre 1 y 100');
      return;
    }
    if (_tagCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Ingresa una etiqueta');
      return;
    }
    final isEdit = widget.promo != null;
    if (!isEdit && _selectedProduct == null) {
      setState(() => _error = 'Selecciona un producto');
      return;
    }

    setState(() { _saving = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      final body = {
        if (!isEdit) 'productId': _selectedProduct!.id,
        'discountPercent': discount,
        'tag': _tagCtrl.text.trim(),
        'validUntil': _validUntil.toIso8601String(),
      };
      if (isEdit) {
        final resp = await api.patch(
            '${ApiEndpoints.promos}/${widget.promo!['id']}', data: body);
        widget.onSaved(resp.data['data'] as Map<String, dynamic>);
      } else {
        final resp = await api.post(ApiEndpoints.promos, data: body);
        widget.onSaved(resp.data['data'] as Map<String, dynamic>);
      }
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
    // watch para que reconstruya cuando se carguen los productos
    final adminProds    = context.watch<AdminProvider>().products;
    final providerProds = context.watch<ProductProvider>().all;
    // Preferir los productos del admin (incluye todos); si están vacíos, usar los del catálogo
    final products = (adminProds.isNotEmpty ? adminProds : providerProds)
        .where((p) => p.isActive)
        .toList();

    final isEdit = widget.promo != null;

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
            Center(child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: AppColors.divider, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text(isEdit ? 'Editar Promoción' : 'Nueva Promoción',
                style: GoogleFonts.bebasNeue(
                    fontSize: 24, color: AppColors.textPrimary, letterSpacing: 1.5)),
            const SizedBox(height: 20),
            if (!isEdit) ...[
              const Text('Producto', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 8),
              products.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Row(children: [
                        SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(
                                color: AppColors.gold, strokeWidth: 2)),
                        SizedBox(width: 10),
                        Text('Cargando productos…',
                            style: TextStyle(color: AppColors.textHint, fontSize: 13)),
                      ]),
                    )
                  : DropdownButtonFormField<Product>(
                      value: _selectedProduct,
                      hint: const Text('Selecciona un producto'),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      items: products
                          .map((p) => DropdownMenuItem(
                                value: p,
                                child: Text(p.name,
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (p) => setState(() => _selectedProduct = p),
                    ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _discCtrl,
              keyboardType: TextInputType.number,
              maxLength: 3,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Descuento (%)',
                hintText: 'Ej: 20',
                suffixText: '%',
                counterText: '',
              ),
              onChanged: (v) {
                final n = int.tryParse(v);
                if (n != null && n > 100) {
                  _discCtrl.text = '100';
                  _discCtrl.selection =
                      const TextSelection.collapsed(offset: 3);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tagCtrl,
              decoration: const InputDecoration(
                labelText: 'Etiqueta',
                hintText: 'Ej: Oferta del día',
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ShaderMask(
                shaderCallback: (b) => AppColors.goldGradient.createShader(b),
                child: const Icon(Icons.calendar_today_outlined,
                    color: Colors.white, size: 20),
              ),
              title: Text(
                'Válida hasta: ${_validUntil.day}/${_validUntil.month}/${_validUntil.year}',
                style: const TextStyle(fontSize: 13),
              ),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _validUntil,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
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
                      : Text(isEdit ? 'Guardar cambios' : 'Crear Promoción',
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
