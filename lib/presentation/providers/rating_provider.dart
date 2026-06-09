import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_rating.dart';
import '../../domain/entities/user.dart';

class RatingProvider extends ChangeNotifier {
  final _uuid = const Uuid();

  final List<ProductRating> _ratings = [];

  List<ProductRating> get all => List.unmodifiable(_ratings);

  /// Carga todas las reseñas desde el API (solo para admin).
  Future<void> loadAllFromApi(ApiClient api) async {
    try {
      final resp = await api.get(ApiEndpoints.ratings);
      final list = (resp.data['data'] as List? ?? []);
      final loaded = <ProductRating>[];
      for (final j in list) {
        final prod = j['product'] as Map<String, dynamic>? ?? {};
        final user = j['user']   as Map<String, dynamic>? ?? {};
        loaded.add(ProductRating(
          id:              j['id']        as String,
          productId:       j['productId'] as String,
          productName:     prod['name']   as String? ?? '',
          productImageUrl: prod['imageUrl'] as String? ?? '',
          userId:          j['userId']    as String,
          userName:        user['name']   as String? ?? '',
          stars:           (j['stars']    as num).toInt(),
          comment:         j['comment']   as String?,
          ratedAt:         DateTime.parse(j['createdAt'] as String),
        ));
      }
      // Fusionar: reemplazar los que vienen del API, conservar los locales nuevos
      final apiIds = loaded.map((r) => r.id).toSet();
      _ratings.removeWhere((r) => apiIds.contains(r.id));
      _ratings.insertAll(0, loaded);
      notifyListeners();
    } catch (_) {}
  }

  List<ProductRating> forProduct(String productId) =>
      _ratings.where((r) => r.productId == productId).toList();

  bool hasRated(String productId, String userId) =>
      _ratings.any((r) => r.productId == productId && r.userId == userId);

  double averageFor(String productId) {
    final list = forProduct(productId);
    if (list.isEmpty) return 0;
    return list.fold(0.0, (s, r) => s + r.stars) / list.length;
  }

  /// Añade una nueva puntuación. Retorna false si el usuario ya puntuó.
  bool addRating({
    required Product product,
    required User user,
    required int stars,
    String? comment,
  }) {
    if (hasRated(product.id, user.id)) return false;
    _ratings.insert(
      0,
      ProductRating(
        id: _uuid.v4(),
        productId: product.id,
        productName: product.name,
        productImageUrl: product.imageUrl,
        userId: user.id,
        userName: user.name,
        stars: stars,
        comment: comment?.isEmpty == true ? null : comment,
        ratedAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }
}
