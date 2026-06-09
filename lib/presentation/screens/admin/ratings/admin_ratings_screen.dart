import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../domain/entities/product_rating.dart';
import '../../../providers/rating_provider.dart';
import '../../../providers/admin/admin_provider.dart';
import '../../../widgets/admin/admin_bottom_nav.dart';
import '../../../widgets/common/coffee_image.dart';

class AdminRatingsScreen extends StatefulWidget {
  const AdminRatingsScreen({super.key});

  @override
  State<AdminRatingsScreen> createState() => _AdminRatingsScreenState();
}

class _AdminRatingsScreenState extends State<AdminRatingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RatingProvider>().loadAllFromApi(context.read<ApiClient>());
    });
  }

  @override
  Widget build(BuildContext context) {
    final ratings = context.watch<RatingProvider>().all;
    final admin   = context.watch<AdminProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('PUNTUACIONES',
            style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 2)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.go(AppRoutes.adminDashboard),
        ),
      ),
      bottomNavigationBar: AdminBottomNav(
          current: -1, badge: admin.pendingCount),
      body: ratings.isEmpty
          ? _Empty()
          : Column(
              children: [
                _SummaryBar(ratings: ratings),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: ratings.length,
                    itemBuilder: (_, i) => _RatingCard(rating: ratings[i]),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_outline_rounded, size: 64, color: AppColors.textHint),
          SizedBox(height: 12),
          Text('Sin puntuaciones aún',
              style: TextStyle(color: AppColors.textHint, fontSize: 15)),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final List<ProductRating> ratings;
  const _SummaryBar({required this.ratings});

  @override
  Widget build(BuildContext context) {
    final avg = ratings.isEmpty
        ? 0.0
        : ratings.fold(0.0, (s, r) => s + r.stars) / ratings.length;

    final dist = List.generate(5, (i) {
      final star = 5 - i;
      return ratings.where((r) => r.stars == star).length;
    });

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.espresso, AppColors.espressoMedium]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          // Promedio grande
          Column(
            children: [
              ShaderMask(
                shaderCallback: (b) => AppColors.goldGradient.createShader(b),
                child: Text(avg.toStringAsFixed(1),
                    style: GoogleFonts.bebasNeue(
                        fontSize: 48, color: Colors.white, letterSpacing: 1)),
              ),
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < avg.round()
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: i < avg.round() ? AppColors.gold : Colors.white30,
                    size: 14,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text('${ratings.length} reseñas',
                  style: const TextStyle(
                      color: Colors.white60, fontSize: 11)),
            ],
          ),
          const SizedBox(width: 20),
          // Barras por estrella
          Expanded(
            child: Column(
              children: List.generate(5, (i) {
                final star = 5 - i;
                final count = dist[i];
                final ratio =
                    ratings.isEmpty ? 0.0 : count / ratings.length;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text('$star',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 10)),
                      const SizedBox(width: 4),
                      const Icon(Icons.star_rounded,
                          color: AppColors.gold, size: 10),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            backgroundColor: Colors.white12,
                            valueColor: const AlwaysStoppedAnimation(
                                AppColors.gold),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('$count',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 10)),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingCard extends StatelessWidget {
  final ProductRating rating;
  const _RatingCard({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoffeeImage(
            url: rating.productImageUrl,
            width: 56,
            height: 56,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        rating.productName,
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Estrellas
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < rating.stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: i < rating.stars
                              ? AppColors.gold
                              : AppColors.divider,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  rating.userName,
                  style: const TextStyle(
                      color: AppColors.textHint, fontSize: 12),
                ),
                if (rating.comment != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '"${rating.comment}"',
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic,
                          height: 1.4),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  _timeAgo(rating.ratedAt),
                  style: const TextStyle(
                      color: AppColors.textHint, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    return 'Hace ${diff.inDays} día${diff.inDays > 1 ? "s" : ""}';
  }
}
