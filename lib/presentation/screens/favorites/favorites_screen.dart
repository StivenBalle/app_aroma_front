import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/common/coffee_image.dart';
import '../../../core/utils/price_formatter.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Favoritos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (favs.count > 0)
            TextButton(
              onPressed: () => _confirmClearAll(context, favs),
              child: const Text('Limpiar',
                  style: TextStyle(color: AppColors.error)),
            ),
        ],
      ),
      body: favs.favorites.isEmpty
          ? _EmptyFavorites()
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: favs.favorites.length,
              itemBuilder: (_, i) => _FavoriteItem(
                product: favs.favorites[i],
                onRemove: () =>
                    _confirmRemove(context, favs, favs.favorites[i].id),
              ),
            ),
    );
  }

  void _confirmRemove(
      BuildContext context, FavoritesProvider favs, String id) {
    showDialog(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: 'Quitar de favoritos',
        message: '¿Deseas quitar este producto de tus favoritos?',
        onConfirm: () => favs.remove(id),
      ),
    );
  }

  void _confirmClearAll(BuildContext context, FavoritesProvider favs) {
    showDialog(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: 'Limpiar favoritos',
        message: '¿Deseas quitar todos tus productos favoritos?',
        onConfirm: () {
          for (final p in List.from(favs.favorites)) {
            favs.remove(p.id);
          }
        },
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: const BoxDecoration(
              color: AppColors.goldContainer,
              shape: BoxShape.circle,
            ),
            child: ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.favorite_outline,
                  size: 48, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Sin favoritos aún',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            'Toca el ♡ en cualquier producto\npara guardarlo aquí',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textHint, height: 1.5),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Explorar productos',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteItem extends StatelessWidget {
  final dynamic product;
  final VoidCallback onRemove;

  const _FavoriteItem({required this.product, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.productDetail, extra: product),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            CoffeeImage(
              url: product.imageUrl,
              width: 72,
              height: 72,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (b) =>
                            AppColors.goldGradient.createShader(b),
                        child: const Icon(Icons.star_rounded,
                            size: 14, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      Text('${product.rating}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    PriceFormatter.format(product.price.toDouble()),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.gold),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onRemove,
              icon: ShaderMask(
                shaderCallback: (b) => AppColors.goldGradient.createShader(b),
                child: const Icon(Icons.favorite, color: Colors.white, size: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onConfirm;

  const _ConfirmDialog({
    required this.title,
    required this.message,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      content: Text(message,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () {
            onConfirm();
            Navigator.of(context).pop();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Sí, quitar'),
        ),
      ],
    );
  }
}
