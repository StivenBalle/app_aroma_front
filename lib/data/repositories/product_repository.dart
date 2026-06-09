import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/nutritional_info.dart';

class ProductRepository {
  final ApiClient _api;

  // Caché en memoria para no recargar en cada filtro
  List<Product> _cache = [];
  List<Product> _popularCache = [];

  ProductRepository(this._api);

  // ── Cargar desde el API y poblar caché ────────────────────────────────────
  Future<List<Product>> fetchAll() async {
    try {
      final res = await _api.get(ApiEndpoints.products);
      final list = (res.data['data'] as List)
          .map((j) => _mapProduct(j as Map<String, dynamic>))
          .toList();
      _cache = list;
      return list;
    } on DioException catch (e) {
      throw e.message ?? 'Error al cargar productos';
    }
  }

  Future<List<Product>> fetchPopular() async {
    try {
      final res = await _api.get(ApiEndpoints.popular);
      final list = (res.data['data'] as List)
          .map((j) => _mapProduct(j as Map<String, dynamic>))
          .toList();
      _popularCache = list;
      return list;
    } on DioException catch (e) {
      throw e.message ?? 'Error al cargar populares';
    }
  }

  // ── Getters síncronos sobre la caché ──────────────────────────────────────
  List<Product> getAll()     => _cache;
  List<Product> getPopular() => _popularCache;

  List<Product> getByCategory(ProductCategory category) =>
      _cache.where((p) => p.category == category).toList();

  List<Product> search(String query) {
    final q = query.toLowerCase();
    return _cache
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q))
        .toList();
  }

  Product? getById(String id) {
    try {
      return _cache.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  // ── Mapear JSON → Product ─────────────────────────────────────────────────
  static Product _mapProduct(Map<String, dynamic> j) {
    NutritionalInfo? nutri;
    if (j['nutritionalInfo'] is Map<String, dynamic>) {
      nutri = NutritionalInfo.fromJson(j['nutritionalInfo'] as Map<String, dynamic>);
    }
    return Product(
      id: j['id'] as String,
      name: j['name'] as String,
      description: j['description'] as String,
      price: (j['price'] as num).toDouble(),
      imageUrl: j['imageUrl'] as String,
      category: _mapCategory(j['category'] as String),
      rating: (j['rating'] as num).toDouble(),
      reviewCount: (j['reviewCount'] as num).toInt(),
      sizes: (j['sizes'] as List).map((s) => s.toString()).toList(),
      isPopular: (j['isPopular'] as bool?) ?? false,
      stock: (j['stock'] as num?)?.toInt() ?? 10,
      isActive: (j['isActive'] as bool?) ?? true,
      nutritionalInfo: nutri,
    );
  }

  static ProductCategory _mapCategory(String raw) {
    switch (raw) {
      case 'HOT_COFFEE':  return ProductCategory.hotCoffee;
      case 'COLD_COFFEE': return ProductCategory.coldCoffee;
      default:            return ProductCategory.other;
    }
  }
}
