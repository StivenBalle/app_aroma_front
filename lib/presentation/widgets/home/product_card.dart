import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../domain/entities/product.dart';
import '../../../presentation/providers/favorites_provider.dart';
import '../../../presentation/providers/rating_provider.dart';
import '../common/coffee_image.dart';
import '../../../core/utils/price_formatter.dart';

class ProductCard extends StatelessWidget {
  final Product product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<FavoritesProvider>();
    final isFav = favs.isFavorite(product.id);
    final ratings = context.watch<RatingProvider>();
    final localReviews = ratings.forProduct(product.id);
    final reviewCount = localReviews.isNotEmpty
        ? localReviews.length
        : product.reviewCount;
    final avgRating = localReviews.isNotEmpty
        ? ratings.averageFor(product.id)
        : product.rating;

    return GestureDetector(
      onTap: () => context.push(AppRoutes.productDetail, extra: product),
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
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
            Stack(
              children: [
                CoffeeImage(
                  url: product.imageUrl,
                  height: 120,
                  width: double.infinity,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18)),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => favs.toggle(product),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isFav
                            ? AppColors.gold.withOpacity(0.15)
                            : Colors.white,
                        shape: BoxShape.circle,
                        border: isFav
                            ? Border.all(
                                color: AppColors.gold.withOpacity(0.4),
                                width: 1)
                            : null,
                      ),
                      child: isFav
                          ? ShaderMask(
                              shaderCallback: (b) =>
                                  AppColors.goldGradient.createShader(b),
                              child: const Icon(Icons.favorite,
                                  size: 15, color: Colors.white),
                            )
                          : const Icon(Icons.favorite_outline,
                              size: 15, color: AppColors.textHint),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (b) =>
                            AppColors.goldGradient.createShader(b),
                        child: const Icon(Icons.star_rounded,
                            size: 13, color: Colors.white),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        reviewCount == 0
                            ? 'Sin reseñas'
                            : '${avgRating.toStringAsFixed(1)} ($reviewCount)',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        PriceFormatter.format(product.price),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: AppColors.textPrimary),
                      ),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          gradient: AppColors.goldGradient,
                          borderRadius:
                              BorderRadius.all(Radius.circular(8)),
                        ),
                        child: const Icon(Icons.add,
                            size: 14, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
