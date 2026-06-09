import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../domain/entities/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/rating_provider.dart';

class RatingBottomSheet extends StatefulWidget {
  final Product product;

  const RatingBottomSheet({super.key, required this.product});

  /// Muestra el sheet y devuelve true si se envió la puntuación.
  static Future<bool?> show(BuildContext context, Product product) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RatingBottomSheet(product: product),
    );
  }

  @override
  State<RatingBottomSheet> createState() => _RatingBottomSheetState();
}

class _RatingBottomSheetState extends State<RatingBottomSheet> {
  int _selected = 0;
  int _hovered = 0;
  final _commentCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selected == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos 1 estrella')),
      );
      return;
    }
    setState(() => _submitting = true);

    final ratingProvider = context.read<RatingProvider>();
    final user           = context.read<AuthProvider>().user;
    final api            = context.read<ApiClient>();

    if (user == null) {
      Navigator.of(context).pop(false);
      return;
    }

    try {
      // Guardar en la base de datos
      await api.post(ApiEndpoints.ratings, data: {
        'productId': widget.product.id,
        'stars': _selected,
        if (_commentCtrl.text.trim().isNotEmpty) 'comment': _commentCtrl.text.trim(),
      });

      // Actualizar estado local solo si la petición fue exitosa
      ratingProvider.addRating(
        product: widget.product,
        user: user,
        stars: _selected,
        comment: _commentCtrl.text,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().contains('Ya calificaste')
              ? 'Ya calificaste este producto'
              : 'Error al enviar la reseña. Intenta de nuevo.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ratingProvider = context.watch<RatingProvider>();
    final user = context.watch<AuthProvider>().user;
    final alreadyRated = user != null &&
        ratingProvider.hasRated(widget.product.id, user.id);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Imagen del producto
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              widget.product.imageUrl,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 80,
                height: 80,
                color: AppColors.goldContainer,
                child: const Icon(Icons.coffee_rounded,
                    color: AppColors.gold, size: 40),
              ),
            ),
          ),
          const SizedBox(height: 14),

          Text(
            widget.product.name,
            style: GoogleFonts.bebasNeue(
              fontSize: 24,
              color: AppColors.textPrimary,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            alreadyRated
                ? 'Ya puntuaste este producto'
                : '¿Cómo calificarías este café?',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          if (alreadyRated)
            _AlreadyRated(
              stars: ratingProvider
                  .forProduct(widget.product.id)
                  .firstWhere((r) => r.userId == user!.id)
                  .stars,
            )
          else ...[
            // Estrellas interactivas
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final starVal = i + 1;
                final filled = starVal <= (_hovered > 0 ? _hovered : _selected);
                return GestureDetector(
                  onTap: () => setState(() {
                    _selected = starVal;
                    _hovered = 0;
                  }),
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _hovered = starVal),
                    onExit: (_) => setState(() => _hovered = 0),
                    child: AnimatedScale(
                      scale: filled ? 1.15 : 1.0,
                      duration: const Duration(milliseconds: 150),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          filled ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 44,
                          color: filled ? AppColors.gold : AppColors.divider,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            // Etiqueta descriptiva
            if (_selected > 0)
              Text(
                _label(_selected),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.gold,
                ),
              ),
            const SizedBox(height: 20),

            // Comentario opcional
            TextField(
              controller: _commentCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Deja un comentario (opcional)',
                hintStyle: GoogleFonts.poppins(
                    fontSize: 13, color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
            const SizedBox(height: 24),

            // Botón enviar
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: _selected > 0
                      ? AppColors.goldGradient
                      : const LinearGradient(
                          colors: [Color(0xFFCCCCCC), Color(0xFFAAAAAA)]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'Enviar puntuación',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15),
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _label(int s) {
    switch (s) {
      case 1: return '😞 Muy malo';
      case 2: return '😐 Regular';
      case 3: return '🙂 Bueno';
      case 4: return '😊 Muy bueno';
      case 5: return '🤩 ¡Excelente!';
      default: return '';
    }
  }
}

class _AlreadyRated extends StatelessWidget {
  final int stars;
  const _AlreadyRated({required this.stars});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) => Icon(
            i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 40,
            color: i < stars ? AppColors.gold : AppColors.divider,
          )),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.goldContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Ya puntuaste este producto con $stars ★',
            style: GoogleFonts.poppins(
                color: AppColors.goldDark,
                fontWeight: FontWeight.w600,
                fontSize: 13),
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cerrar',
              style: GoogleFonts.poppins(color: AppColors.textSecondary)),
        ),
      ],
    );
  }
}
