import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/product.dart';

class FavoritesProvider extends ChangeNotifier {
  String? _userId;

  // Clave con prefijo de usuario para que cada cuenta tenga sus propios favoritos
  String get _key => _userId != null ? 'favs_$_userId' : 'favs_guest';

  final List<Product> _favorites = [];

  List<Product> get favorites => List.unmodifiable(_favorites);
  bool isFavorite(String productId) =>
      _favorites.any((p) => p.id == productId);
  int get count => _favorites.length;

  FavoritesProvider();   // No carga nada hasta que se llame init()

  /// Inicializa el provider para un usuario concreto.
  /// Limpia los datos anteriores y carga los del nuevo usuario.
  Future<void> init(String userId) async {
    if (_userId == userId) return;   // ya estamos con este usuario
    _userId = userId;
    _favorites.clear();
    await _load();
  }

  // ── Cargar desde SharedPreferences ──────────────────────────────────────────
  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      _favorites.addAll(list.map(_fromMap));
      notifyListeners();
    } catch (_) {}
  }

  // ── Guardar en SharedPreferences ─────────────────────────────────────────────
  Future<void> _save() async {
    if (_userId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(_favorites.map(_toMap).toList()));
    } catch (_) {}
  }

  void toggle(Product product) {
    if (isFavorite(product.id)) {
      _favorites.removeWhere((p) => p.id == product.id);
    } else {
      _favorites.add(product);
    }
    notifyListeners();
    _save();
  }

  void remove(String productId) {
    _favorites.removeWhere((p) => p.id == productId);
    notifyListeners();
    _save();
  }

  /// Limpia favoritos y resetea el usuario al cerrar sesión.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (_userId != null) await prefs.remove(_key);
    _favorites.clear();
    _userId = null;
    notifyListeners();
  }

  // ── Mappers mínimos para serializar el producto ───────────────────────────────
  static Map<String, dynamic> _toMap(Product p) => {
        'id': p.id,
        'name': p.name,
        'description': p.description,
        'price': p.price,
        'imageUrl': p.imageUrl,
        'category': p.category.name,
        'rating': p.rating,
        'reviewCount': p.reviewCount,
        'sizes': p.sizes,
        'isPopular': p.isPopular,
        'stock': p.stock,
        'isActive': p.isActive,
      };

  static Product _fromMap(Map<String, dynamic> j) => Product(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
        price: (j['price'] as num).toDouble(),
        imageUrl: j['imageUrl'] as String? ?? '',
        category: _catFromName(j['category'] as String? ?? ''),
        rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
        reviewCount: (j['reviewCount'] as num?)?.toInt() ?? 0,
        sizes: (j['sizes'] as List).map((s) => s.toString()).toList(),
        isPopular: (j['isPopular'] as bool?) ?? false,
        stock: (j['stock'] as num?)?.toInt() ?? 10,
        isActive: (j['isActive'] as bool?) ?? true,
      );

  static ProductCategory _catFromName(String name) {
    switch (name) {
      case 'hotCoffee':
        return ProductCategory.hotCoffee;
      case 'coldCoffee':
        return ProductCategory.coldCoffee;
      default:
        return ProductCategory.other;
    }
  }
}
