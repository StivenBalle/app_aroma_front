import 'package:flutter/foundation.dart';
import '../../data/repositories/product_repository.dart';
import '../../domain/entities/product.dart';

class ProductProvider extends ChangeNotifier {
  final ProductRepository _repository;

  ProductProvider(this._repository);

  ProductCategory? _selectedCategory;
  String           _searchQuery = '';
  bool             _loading     = false;
  String?          _error;
  String           _sortMode    = 'Relevancia';
  double           _minPrice    = 0;
  double           _maxPrice    = 10000;

  bool             get loading          => _loading;
  String?          get error            => _error;
  ProductCategory? get selectedCategory => _selectedCategory;

  // ── Carga inicial desde el API ─────────────────────────────────────────────
  Future<void> loadProducts() async {
    if (_loading) return;
    await _fetchFromApi();
  }

  /// Fuerza una recarga aunque ya haya datos en caché (p.ej. al volver al foco).
  Future<void> forceRefresh() => _fetchFromApi();

  Future<void> _fetchFromApi() async {
    _loading = true;
    _error   = null;
    notifyListeners();

    try {
      await Future.wait([
        _repository.fetchAll(),
        _repository.fetchPopular(),
      ]);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ── Getters sobre la caché ────────────────────────────────────────────────
  List<Product> get all     => _repository.getAll();
  List<Product> get popular => _repository.getPopular();

  List<Product> get filtered {
    List<Product> list;
    if (_searchQuery.isNotEmpty) {
      list = _repository.search(_searchQuery);
    } else if (_selectedCategory != null) {
      list = _repository.getByCategory(_selectedCategory!);
    } else {
      list = _repository.getAll();
    }
    // Filtro de precio
    list = list
        .where((p) => p.price >= _minPrice && p.price <= _maxPrice)
        .toList();
    // Ordenamiento
    switch (_sortMode) {
      case 'Precio: menor':
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'Precio: mayor':
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'Mejor calificados':
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      default:
        break;
    }
    return list;
  }

  void applyFilter({required String sort, required double minPrice, required double maxPrice}) {
    _sortMode = sort;
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    notifyListeners();
  }

  void clearFilter() {
    _sortMode = 'Relevancia';
    _minPrice = 0;
    _maxPrice = 10000;
    _searchQuery = '';
    _selectedCategory = null;
    notifyListeners();
  }

  // ── Acciones ──────────────────────────────────────────────────────────────
  void selectCategory(ProductCategory? cat) {
    _selectedCategory = _selectedCategory == cat ? null : cat;
    notifyListeners();
  }

  void search(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery      = '';
    _selectedCategory = null;
    notifyListeners();
  }
}
