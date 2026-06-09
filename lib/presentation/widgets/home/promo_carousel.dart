import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/entities/promo.dart';
import '../../providers/cart_provider.dart';
import '../common/smart_dots_indicator.dart';
import '../../../core/utils/price_formatter.dart';

class PromoCarousel extends StatefulWidget {
  const PromoCarousel({super.key});

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel> {
  late final PageController _ctrl;
  double _page = 0;
  List<Promo> _promos = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController(viewportFraction: 0.82, initialPage: 0);
    _ctrl.addListener(() {
      if (mounted) setState(() => _page = _ctrl.page ?? 0);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPromos());
  }

  Future<void> _loadPromos() async {
    try {
      final api = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.promos);
      final list = (resp.data['data'] as List? ?? [])
          .map((j) => _mapPromo(j as Map<String, dynamic>))
          .whereType<Promo>()
          .toList();
      if (mounted) setState(() { _promos = list; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Promo? _mapPromo(Map<String, dynamic> j) {
    try {
      final prod = j['product'] as Map<String, dynamic>;
      final product = Product(
        id: prod['id'] as String,
        name: prod['name'] as String,
        description: '',
        price: (prod['price'] as num).toDouble(),
        imageUrl: prod['imageUrl'] as String? ?? '',
        category: ProductCategory.other,
        rating: 0.0,
        reviewCount: 0,
        sizes: ['250ml'],
      );
      return Promo(
        id: j['id'] as String,
        product: product,
        discountPercent: (j['discountPercent'] as num).toDouble(),
        tag: j['tag'] as String? ?? '',
        validUntil: DateTime.parse(j['validUntil'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final promos = _promos;

    // Si está cargando o no hay promos, no mostrar la sección
    if (_loading) return const SizedBox.shrink();

    if (promos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Promociones',
                style: GoogleFonts.bebasNeue(
                    fontSize: 22,
                    color: AppColors.textPrimary,
                    letterSpacing: 1.2)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Column(
                children: [
                  Icon(Icons.local_offer_outlined,
                      size: 36, color: AppColors.textHint),
                  SizedBox(height: 8),
                  Text('No hay promociones disponibles',
                      style: TextStyle(
                          color: AppColors.textHint, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Título de sección
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Promociones',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 22,
                      color: AppColors.textPrimary,
                      letterSpacing: 1.2)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${promos.length} activas',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Carrusel
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _ctrl,
            itemCount: promos.length,
            itemBuilder: (context, index) {
              return _PromoCard(
                promo: promos[index],
                pageValue: _page,
                index: index,
              );
            },
          ),
        ),

        const SizedBox(height: 12),

        // Dots indicator
        Center(
          child: SmartDotsIndicator(
            count: promos.length,
            currentPage: _page,
            maxVisible: 5,
            activeColor: AppColors.gold,
            inactiveColor: AppColors.divider,
          ),
        ),
      ],
    );
  }
}

// ── Tarjeta de promoción ──────────────────────────────────────────────────────
class _PromoCard extends StatelessWidget {
  final Promo promo;
  final double pageValue;
  final int index;

  const _PromoCard({
    required this.promo,
    required this.pageValue,
    required this.index,
  });

  /// Distancia normalizada del item al centro del viewport [0..1]
  double get _distance => (pageValue - index).abs().clamp(0.0, 1.0);

  /// La imagen escala de 1.18 (activa) a 1.0 (inactiva)
  double get _imageScale => 1.18 - (_distance * 0.18);

  /// La card en sí baja un poco cuando no es la activa
  double get _cardScale => 1.0 - (_distance * 0.04);

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    final p = promo.product;

    return Transform.scale(
      scale: _cardScale,
      child: GestureDetector(
        onTap: () => context.push(AppRoutes.productDetail, extra: p),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.espresso
                    .withOpacity(0.15 + (1 - _distance) * 0.1),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                // ── Imagen con zoom animado ────────────────────────────
                Positioned.fill(
                  child: AnimatedScale(
                    scale: _imageScale,
                    duration: const Duration(milliseconds: 10),
                    curve: Curves.easeOut,
                    child: Image.network(
                      p.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.goldContainer,
                        child: const Icon(Icons.coffee_rounded,
                            color: AppColors.gold, size: 48),
                      ),
                    ),
                  ),
                ),

                // ── Gradiente oscuro sobre imagen ──────────────────────
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.espresso.withOpacity(0.55),
                          AppColors.espresso.withOpacity(0.92),
                        ],
                        stops: const [0.3, 0.6, 1.0],
                      ),
                    ),
                  ),
                ),

                // ── Badge de descuento (arriba izquierda) ─────────────
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.gold.withOpacity(0.4),
                            blurRadius: 8)
                      ],
                    ),
                    child: Text(
                      '-${promo.discountPercent.toStringAsFixed(0)}%',
                      style: GoogleFonts.bebasNeue(
                          color: Colors.white,
                          fontSize: 16,
                          letterSpacing: 1),
                    ),
                  ),
                ),

                // ── Tag (arriba derecha) ───────────────────────────────
                Positioned(
                  top: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.4), width: 1),
                    ),
                    child: Text(
                      promo.tag,
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),

                // ── Info producto (abajo) ──────────────────────────────
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                p.name,
                                style: GoogleFonts.bebasNeue(
                                    color: Colors.white,
                                    fontSize: 20,
                                    letterSpacing: 1),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  // Precio tachado
                                  Text(
                                    PriceFormatter.format(promo.originalPrice),
                                    style: GoogleFonts.poppins(
                                      color:
                                          Colors.white.withOpacity(0.6),
                                      fontSize: 11,
                                      decoration:
                                          TextDecoration.lineThrough,
                                      decorationColor:
                                          Colors.white.withOpacity(0.6),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Precio con descuento
                                  Text(
                                    PriceFormatter.format(promo.discountedPrice),
                                    style: GoogleFonts.poppins(
                                        color: AppColors.goldLight,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Botón añadir al carrito
                        GestureDetector(
                          onTap: () {
                            cart.addItem(p, p.sizes.first,
                                unitPrice: promo.discountedPrice);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    '${p.name} agregado · ${PriceFormatter.format(promo.discountedPrice)}'),
                                backgroundColor: AppColors.espresso,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(12)),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              gradient: AppColors.goldGradient,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.add_shopping_cart_rounded,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Contador de tiempo ────────────────────────────────
                Positioned(
                  bottom: 54,
                  right: 14,
                  child: _CountdownChip(validUntil: promo.validUntil),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Chip de tiempo restante ───────────────────────────────────────────────────
class _CountdownChip extends StatelessWidget {
  final DateTime validUntil;
  const _CountdownChip({required this.validUntil});

  @override
  Widget build(BuildContext context) {
    final diff = validUntil.difference(DateTime.now());
    final String text;
    if (diff.inHours >= 24) {
      text = '${diff.inDays}d restantes';
    } else if (diff.inHours > 0) {
      text = '${diff.inHours}h ${diff.inMinutes % 60}m';
    } else {
      text = '${diff.inMinutes}min';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.access_time_rounded,
            size: 10, color: Colors.white.withOpacity(0.7)),
        const SizedBox(width: 3),
        Text(text,
            style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.7),
                fontSize: 9,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}
