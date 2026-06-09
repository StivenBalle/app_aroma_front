import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../domain/entities/cart_item.dart' show kExtraShotPrice;
import '../../../domain/entities/product.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/rating_provider.dart';
import '../../widgets/common/coffee_image.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/rating_bottom_sheet.dart';
import '../../widgets/common/thank_you_dialog.dart';
import '../../providers/auth_provider.dart';
import '../../../core/utils/price_formatter.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late String _selectedSize;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.product.sizes.first;
  }

  /// Calcula el precio unitario según el índice del tamaño seleccionado.
  double get _sizePrice {
    final sizes = widget.product.sizes;
    final idx = sizes.indexOf(_selectedSize);
    const multipliers = [1.0, 1.2, 1.4, 1.6, 1.8];
    final m = (idx >= 0 && idx < multipliers.length) ? multipliers[idx] : 1.0;
    return (widget.product.price * m).roundToDouble();
  }

  void _openCustomization() {
    final sizePrice = _sizePrice;
    _CustomizationSheet.show(
      context,
      product: widget.product,
      selectedSize: _selectedSize,
      quantity: _quantity,
      sizeUnitPrice: sizePrice,
      onAdd: (milkType, sugarLevel, extraShots, notes) {
        final cart = context.read<CartProvider>();
        for (var i = 0; i < _quantity; i++) {
          cart.addItem(
            widget.product,
            _selectedSize,
            unitPrice: sizePrice,
            milkType: milkType,
            sugarLevel: sugarLevel,
            extraShots: extraShots,
            notes: notes,
          );
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.product.name} agregado al carrito'),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        context.pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.45,
                child: Stack(
                  children: [
                    CoffeeImage(
                      url: p.imageUrl,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66000000), Colors.transparent],
                        ),
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 8,
                      left: 16,
                      child: GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                              color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.arrow_back_ios_rounded,
                              size: 18, color: AppColors.textPrimary),
                        ),
                      ),
                    ),
                    // ── Botón compartir ──────────────────────────────
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 8,
                      right: 60,
                      child: GestureDetector(
                        onTap: () => Share.share(
                          '¡Mira este café en Aroma de la Serranía!\n\n'
                          '${p.name}\n${p.description}\n\n'
                          'Precio desde ${PriceFormatter.format(p.price)}\n\n'
                          'Descárgala en: https://aromaserranía.com/app',
                          subject: p.name,
                        ),
                        child: Container(
                          width: 38, height: 38,
                          decoration: const BoxDecoration(
                              color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.share_outlined,
                              size: 18, color: AppColors.textPrimary),
                        ),
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 8,
                      right: 16,
                      child: Consumer<FavoritesProvider>(
                        builder: (_, favs, __) {
                          final isFav = favs.isFavorite(p.id);
                          return GestureDetector(
                            onTap: () => favs.toggle(p),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isFav
                                    ? AppColors.gold.withOpacity(0.15)
                                    : Colors.white,
                                shape: BoxShape.circle,
                                border: isFav
                                    ? Border.all(
                                        color: AppColors.gold, width: 1.5)
                                    : null,
                              ),
                              child: isFav
                                  ? ShaderMask(
                                      shaderCallback: (b) => AppColors
                                          .goldGradient
                                          .createShader(b),
                                      child: const Icon(Icons.favorite,
                                          size: 18, color: Colors.white),
                                    )
                                  : const Icon(Icons.favorite_outline,
                                      size: 18,
                                      color: AppColors.textSecondary),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(p.name,
                                  style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary)),
                            ),
                            Text(PriceFormatter.format(_sizePrice),
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.star_rounded,
                                color: p.reviewCount > 0
                                    ? AppColors.star
                                    : AppColors.textHint,
                                size: 18),
                            const SizedBox(width: 4),
                            Text(
                              p.reviewCount == 0
                                  ? 'Sin reseñas aún'
                                  : '${p.rating.toStringAsFixed(1)} (${p.reviewCount} reseña${p.reviewCount == 1 ? '' : 's'})',
                              style: TextStyle(
                                  color: p.reviewCount > 0
                                      ? AppColors.textSecondary
                                      : AppColors.textHint,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Text(AppStrings.description,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(p.description,
                            style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                                height: 1.6)),
                        const SizedBox(height: 24),
                        const Text(AppStrings.volumePack,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 16)),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: p.sizes.map((size) {
                            final selected = size == _selectedSize;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedSize = size),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(20),
                                  border: selected
                                      ? null
                                      : Border.all(color: AppColors.divider),
                                ),
                                child: Text(size,
                                    style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13)),
                              ),
                            );
                          }).toList(),
                        ),
                        // ── Información nutricional ──────────────────
                        if (p.nutritionalInfo != null &&
                            !p.nutritionalInfo!.isEmpty) ...[
                          const SizedBox(height: 24),
                          _NutritionalSection(info: p.nutritionalInfo!),
                        ],
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Cantidad',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16)),
                            Row(
                              children: [
                                _qBtn(Icons.remove,
                                    () => setState(() => _quantity = (_quantity - 1).clamp(1, 10))),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  child: Text('$_quantity',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 18)),
                                ),
                                _qBtn(Icons.add,
                                    () => setState(() => _quantity = (_quantity + 1).clamp(1, 10)),
                                    filled: true),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          label:
                              '${AppStrings.addToCart} — ${PriceFormatter.format(_sizePrice * _quantity)}',
                          onPressed: _openCustomization,
                        ),
                        const SizedBox(height: 12),
                        _RateButton(product: p),
                        const SizedBox(height: 24),
                        _ReviewsSection(productId: p.id),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qBtn(IconData icon, VoidCallback onTap, {bool filled = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            size: 18, color: filled ? Colors.white : AppColors.textPrimary),
      ),
    );
  }
}

// ── Sección nutricional ───────────────────────────────────────────────────────
class _NutritionalSection extends StatelessWidget {
  final NutritionalInfo info;
  const _NutritionalSection({required this.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.info_outline_rounded,
                size: 16, color: AppColors.textSecondary),
            SizedBox(width: 8),
            Text('Información nutricional',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary)),
          ]),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (info.calories != null)
                _Chip('${info.calories!.toInt()} kcal', Icons.local_fire_department_outlined),
              if (info.protein != null)
                _Chip('${info.protein}g proteína', Icons.fitness_center_rounded),
              if (info.carbs != null)
                _Chip('${info.carbs}g carbos', Icons.grain_rounded),
              if (info.fat != null)
                _Chip('${info.fat}g grasa', Icons.opacity_rounded),
              if (info.fiber != null)
                _Chip('${info.fiber}g fibra', Icons.grass_rounded),
              if (info.sugar != null)
                _Chip('${info.sugar}g azúcar', Icons.cake_outlined),
            ],
          ),
          if (info.allergens.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Alérgenos:',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: info.allergens.map((a) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.error.withOpacity(0.2)),
                ),
                child: Text(a,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.error,
                        fontWeight: FontWeight.w600)),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _Chip(String label, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(color: AppColors.shadow, blurRadius: 3, offset: Offset(0, 1))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppColors.gold),
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ],
        ),
      );
}

// ── Hoja de personalización ───────────────────────────────────────────────────
class _CustomizationSheet extends StatefulWidget {
  final Product product;
  final String selectedSize;
  final int quantity;
  final double sizeUnitPrice;
  final void Function(String? milk, String? sugar, int shots, String? notes)
      onAdd;

  const _CustomizationSheet({
    required this.product,
    required this.selectedSize,
    required this.quantity,
    required this.sizeUnitPrice,
    required this.onAdd,
  });

  static Future<void> show(
    BuildContext context, {
    required Product product,
    required String selectedSize,
    required int quantity,
    required double sizeUnitPrice,
    required void Function(
            String? milk, String? sugar, int shots, String? notes)
        onAdd,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CustomizationSheet(
        product: product,
        selectedSize: selectedSize,
        quantity: quantity,
        sizeUnitPrice: sizeUnitPrice,
        onAdd: onAdd,
      ),
    );
  }

  @override
  State<_CustomizationSheet> createState() => _CustomizationSheetState();
}

class _CustomizationSheetState extends State<_CustomizationSheet> {
  String? _milk;
  String? _sugar;
  int _shots = 0;
  final _notesCtrl = TextEditingController();

  static const _milkOptions = ['Entera', 'Descremada', 'Vegetal', 'Sin leche'];
  static const _sugarOptions = [
    'Sin azúcar',
    'Poco dulce',
    'Normal',
    'Extra dulce'
  ];

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: EdgeInsets.fromLTRB(24, 24, 24, bottom + 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.tune_rounded,
                    color: AppColors.gold, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Personaliza tu ${widget.product.name}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Leche
            _sectionTitle('Tipo de leche'),
            const SizedBox(height: 10),
            _chipRow(_milkOptions, _milk, (v) => setState(() => _milk = v)),
            const SizedBox(height: 20),

            // Azúcar
            _sectionTitle('Nivel de azúcar'),
            const SizedBox(height: 10),
            _chipRow(
                _sugarOptions, _sugar, (v) => setState(() => _sugar = v)),
            const SizedBox(height: 20),

            // Shots extra
            _sectionTitle('Shots extra de espresso'),
            const SizedBox(height: 10),
            Row(
              children: [
                _shotBtn(Icons.remove,
                    _shots > 0 ? () => setState(() => _shots--) : null),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text('$_shots',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                ),
                _shotBtn(Icons.add,
                    _shots < 3 ? () => setState(() => _shots++) : null),
                const SizedBox(width: 12),
                Text(
                  _shots == 0
                      ? 'Sin shots extra'
                      : '+${PriceFormatter.format(_shots * kExtraShotPrice)}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Notas
            _sectionTitle('Notas adicionales (opcional)'),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Ej: sin espuma, muy caliente...',
                hintStyle:
                    const TextStyle(color: AppColors.textHint, fontSize: 13),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(14)),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onAdd(
                      _milk,
                      _sugar,
                      _shots,
                      _notesCtrl.text.trim().isEmpty
                          ? null
                          : _notesCtrl.text.trim(),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Agregar al carrito · ${PriceFormatter.format((widget.sizeUnitPrice + _shots * kExtraShotPrice) * widget.quantity)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14));

  Widget _chipRow(
      List<String> options, String? selected, ValueChanged<String?> onSelect) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final isSel = opt == selected;
        return GestureDetector(
          onTap: () => onSelect(isSel ? null : opt),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSel ? AppColors.espresso : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
              border: isSel
                  ? null
                  : Border.all(color: AppColors.divider),
            ),
            child: Text(opt,
                style: TextStyle(
                    color: isSel ? Colors.white : AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight:
                        isSel ? FontWeight.w600 : FontWeight.w400)),
          ),
        );
      }).toList(),
    );
  }

  Widget _shotBtn(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          gradient: onTap != null ? AppColors.goldGradient : null,
          color: onTap == null ? AppColors.divider : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            size: 18,
            color: onTap != null ? Colors.white : AppColors.textHint),
      ),
    );
  }
}

// ── Sección de reseñas ────────────────────────────────────────────────────────
class _ReviewsSection extends StatelessWidget {
  final String productId;
  const _ReviewsSection({required this.productId});

  @override
  Widget build(BuildContext context) {
    final reviews = context
        .watch<RatingProvider>()
        .forProduct(productId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Reseñas',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(width: 8),
            if (reviews.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('${reviews.length}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (reviews.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            alignment: Alignment.center,
            child: const Text(
              'Aún no hay reseñas. ¡Sé el primero en opinar!',
              style: TextStyle(color: AppColors.textHint, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          )
        else
          ...reviews.map((r) => _ReviewTile(review: r)),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final dynamic review;
  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    review.userName.isNotEmpty
                        ? review.userName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.userName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < review.stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 13,
                          color: i < review.stars
                              ? AppColors.star
                              : AppColors.divider,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _timeAgo(review.ratedAt),
                style: const TextStyle(
                    color: AppColors.textHint, fontSize: 11),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.comment!,
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4)),
          ],
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays < 30) return 'Hace ${diff.inDays} día${diff.inDays > 1 ? "s" : ""}';
    return 'Hace ${(diff.inDays / 30).floor()} mes${(diff.inDays / 30).floor() > 1 ? "es" : ""}';
  }
}

// ── Botón puntuar ─────────────────────────────────────────────────────────────
class _RateButton extends StatelessWidget {
  final Product product;
  const _RateButton({required this.product});

  @override
  Widget build(BuildContext context) {
    final ratingProvider = context.watch<RatingProvider>();
    final user = context.watch<AuthProvider>().user;
    final alreadyRated =
        user != null && ratingProvider.hasRated(product.id, user.id);
    final avg = ratingProvider.averageFor(product.id);

    return GestureDetector(
      onTap: () async {
        final result = await RatingBottomSheet.show(context, product);
        if (result == true && context.mounted) {
          final uid = context.read<AuthProvider>().user?.id ?? '';
          final ratings =
              context.read<RatingProvider>().forProduct(product.id);
          final match = ratings.where((r) => r.userId == uid);
          if (match.isNotEmpty) {
            await ThankYouDialog.show(context, match.first.stars);
          }
        }
      },
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          color: alreadyRated
              ? AppColors.goldContainer
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: alreadyRated
                ? AppColors.gold.withOpacity(0.5)
                : AppColors.divider,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              alreadyRated
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              color:
                  alreadyRated ? AppColors.gold : AppColors.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              alreadyRated
                  ? 'Tu puntuación: ${avg.toStringAsFixed(1)} ★'
                  : 'Puntuar este producto',
              style: TextStyle(
                color: alreadyRated
                    ? AppColors.goldDark
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
