import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/routes/app_router.dart';
import '../../providers/cart_provider.dart';
import '../../providers/loyalty_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/address_provider.dart';
import '../../providers/admin/admin_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../../core/utils/price_formatter.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _deliveryType = 'Recoger en tienda';
  String? _selectedAddressId;     // ID de la dirección seleccionada
  String _selectedTime = '15-20 min';
  final _couponCtrl = TextEditingController();
  bool _couponLoading = false;
  String? _couponError;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final addrProv = context.read<AddressProvider>();
      // Cargar direcciones si aún no están
      if (addrProv.addresses.isEmpty) addrProv.load();
      final def = addrProv.defaultAddress;
      if (def != null && mounted) setState(() => _selectedAddressId = def.id);
    });
  }
  final _timeSlots = ['15-20 min', '25-30 min', '40-50 min'];

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyCoupon() async {
    final code = _couponCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() { _couponLoading = true; _couponError = null; });
    try {
      final api  = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.validateCoupon(code));
      final data = resp.data['data'] as Map<String, dynamic>;
      final pct  = (data['discountPercent'] as num).toDouble();
      if (!mounted) return;
      context.read<LoyaltyProvider>().applyValidatedCoupon(code, pct);
      setState(() { _couponLoading = false; _couponError = null; });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _couponLoading = false;
        _couponError   = 'Cupón inválido, expirado o inactivo';
      });
    }
  }

  Future<void> _placeOrder() async {
    setState(() => _placing = true);
    if (!mounted) return;

    final cart    = context.read<CartProvider>();
    final loyalty = context.read<LoyaltyProvider>();
    final orders  = context.read<OrderProvider>();
    final notifs  = context.read<NotificationsProvider>();
    final admin   = context.read<AdminProvider>();

    try {
      // Obtener el texto de la dirección seleccionada
      String? deliveryAddr;
      if (_deliveryType == 'Domicilio') {
        final addrProvider = context.read<AddressProvider>();
        final sel = _selectedAddressId != null
            ? addrProvider.addresses
                .where((a) => a.id == _selectedAddressId)
                .firstOrNull
            : addrProvider.defaultAddress;
        deliveryAddr = sel?.address;
      }

      final order = await orders.placeOrder(
        items: cart.items.toList(),
        deliveryType: _deliveryType,
        deliveryAddress: deliveryAddr,
        couponCode: loyalty.redeemedCoupon,
      );

      if (!mounted) return;
      if (order == null) throw orders.error ?? 'Error al crear pedido';

      // Sincronizar con panel admin (local, para demo)
      admin.receiveOrder(order);
      loyalty.earnPoints(order.pointsEarned, 'Pedido #${order.id}');
      loyalty.clearCoupon();
      cart.clear();
      notifs.addOrderNotification(order.id, 'Recibido');

      // Recargar productos del API para reflejar el stock actualizado en el admin
      context.read<ProductProvider>().loadProducts();

      setState(() => _placing = false);
      context.go(AppRoutes.orderConfirmation, extra: order);
    } catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart      = context.watch<CartProvider>();
    final loyalty   = context.watch<LoyaltyProvider>();
    final addrProv  = context.watch<AddressProvider>();
    final addresses = addrProv.addresses;
    final discount  = loyalty.couponDiscount;
    final subtotal = cart.total;
    final discountAmt = subtotal * discount;
    final total = subtotal - discountAmt;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Finalizar pedido',
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 1.5)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Tipo de entrega ────────────────────────────────────
            _SectionCard(
              title: 'Tipo de entrega',
              icon: Icons.local_shipping_outlined,
              child: Row(
                children: ['Recoger en tienda', 'Domicilio'].map((type) {
                  final sel = _deliveryType == type;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _deliveryType = type),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          gradient: sel ? AppColors.goldGradient : null,
                          color: sel ? null : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: sel
                              ? null
                              : Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              type == 'Domicilio'
                                  ? Icons.home_outlined
                                  : Icons.storefront_outlined,
                              color:
                                  sel ? Colors.white : AppColors.textSecondary,
                              size: 22,
                            ),
                            const SizedBox(height: 4),
                            Text(type,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: sel
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: sel
                                        ? Colors.white
                                        : AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // ── Dirección (solo domicilio) ──────────────────────────
            if (_deliveryType == 'Domicilio') ...[
              _SectionCard(
                title: 'Dirección de entrega',
                icon: Icons.location_on_outlined,
                child: addresses.isEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'No tienes direcciones guardadas.',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: () => context.push(AppRoutes.addresses),
                            child: const Text(
                              'Agregar dirección →',
                              style: TextStyle(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: addresses.map((addr) {
                          final sel = _selectedAddressId == addr.id;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedAddressId = addr.id),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: sel
                                    ? AppColors.goldContainer
                                    : AppColors.surfaceVariant,
                                borderRadius: BorderRadius.circular(12),
                                border: sel
                                    ? Border.all(
                                        color: AppColors.gold, width: 1.5)
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.radio_button_checked_rounded,
                                      color: sel
                                          ? AppColors.gold
                                          : AppColors.textHint,
                                      size: 18),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(addr.label,
                                            style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: sel
                                                    ? AppColors.goldDark
                                                    : AppColors.textPrimary)),
                                        Text(addr.address,
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: sel
                                                    ? AppColors.goldDark
                                                    : AppColors.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  if (addr.isDefault)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                          gradient: AppColors.goldGradient,
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                      child: const Text('Principal',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Tiempo estimado ─────────────────────────────────────
            _SectionCard(
              title: 'Tiempo estimado',
              icon: Icons.access_time_rounded,
              child: Row(
                children: _timeSlots.map((t) {
                  final sel = _selectedTime == t;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTime = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: sel ? AppColors.goldGradient : null,
                          color: sel ? null : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border:
                              sel ? null : Border.all(color: AppColors.divider),
                        ),
                        child: Text(t,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight:
                                    sel ? FontWeight.w700 : FontWeight.w400,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textSecondary)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // ── Cupón ──────────────────────────────────────────────
            _SectionCard(
              title: 'Cupón de descuento',
              icon: Icons.local_offer_outlined,
              child: loyalty.redeemedCoupon != null
                  ? _AppliedCoupon(
                      code: loyalty.redeemedCoupon!,
                      discount: discount,
                      onRemove: () {
                        loyalty.clearCoupon();
                        _couponCtrl.clear();
                      },
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _couponCtrl,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: InputDecoration(
                                  hintText: 'Ej: CAFE10',
                                  hintStyle: const TextStyle(
                                      color: AppColors.textHint,
                                      fontSize: 13),
                                  filled: true,
                                  fillColor: AppColors.surfaceVariant,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: _couponLoading ? null : _applyCoupon,
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16),
                                decoration: BoxDecoration(
                                  gradient: AppColors.goldGradient,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: _couponLoading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2))
                                      : const Text('Aplicar',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_couponError != null) ...[
                          const SizedBox(height: 6),
                          Text(_couponError!,
                              style: const TextStyle(
                                  color: AppColors.error, fontSize: 12)),
                        ],
                        const SizedBox(height: 8),
                        const Text(
                          'Prueba: CAFE10 · AROMA20 · PROMO15',
                          style: TextStyle(
                              color: AppColors.textHint, fontSize: 11),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),

            // ── Resumen de pago ─────────────────────────────────────
            _SectionCard(
              title: 'Resumen del pedido',
              icon: Icons.receipt_long_outlined,
              child: Column(
                children: [
                  ...cart.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.product.name} × ${item.quantity}',
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary),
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
                  const Divider(height: 20),
                  _summaryRow('Subtotal',
                      PriceFormatter.format(subtotal)),
                  if (discount > 0) ...[
                    const SizedBox(height: 4),
                    _summaryRow(
                        'Descuento (${(discount * 100).toInt()}%)',
                        '- ${PriceFormatter.format(discountAmt)}',
                        color: AppColors.success),
                  ],
                  const SizedBox(height: 4),
                  _summaryRow('Envío', 'Gratis',
                      color: AppColors.gold),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 17)),
                      ShaderMask(
                        shaderCallback: (b) =>
                            AppColors.goldGradient.createShader(b),
                        child: Text(
                          PriceFormatter.format(total),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                              color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            PrimaryButton(
              label: _placing ? '' : 'Confirmar pedido',
              loading: _placing,
              onPressed: cart.isEmpty ? null : _placeOrder,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 13)),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: color ?? AppColors.textPrimary)),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard(
      {required this.title, required this.icon, required this.child});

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShaderMask(
                shaderCallback: (b) =>
                    AppColors.goldGradient.createShader(b),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _AppliedCoupon extends StatelessWidget {
  final String code;
  final double discount;
  final VoidCallback onRemove;
  const _AppliedCoupon(
      {required this.code,
      required this.discount,
      required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppColors.success, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(code,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                        fontSize: 14)),
                Text('${(discount * 100).toInt()}% de descuento aplicado',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close_rounded,
                color: AppColors.textHint, size: 18),
          ),
        ],
      ),
    );
  }
}
