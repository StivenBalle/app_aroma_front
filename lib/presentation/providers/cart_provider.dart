import 'package:flutter/foundation.dart';
import '../../data/repositories/cart_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/product.dart';

class CartProvider extends ChangeNotifier {
  final CartRepository _repository;

  CartProvider(this._repository);

  List<CartItem> get items => _repository.getItems();
  double get total => _repository.total;
  int get itemCount => _repository.itemCount;
  bool get isEmpty => items.isEmpty;

  void addItem(
    Product product,
    String size, {
    double? unitPrice,
    String? milkType,
    String? sugarLevel,
    int extraShots = 0,
    String? notes,
  }) {
    _repository.addItem(
      product,
      size,
      unitPrice: unitPrice,
      milkType: milkType,
      sugarLevel: sugarLevel,
      extraShots: extraShots,
      notes: notes,
    );
    notifyListeners();
  }

  void removeItem(String cartItemId) {
    _repository.removeItem(cartItemId);
    notifyListeners();
  }

  void increment(String cartItemId, {int maxQuantity = 99}) {
    _repository.increment(cartItemId, maxQuantity: maxQuantity);
    notifyListeners();
  }

  void decrement(String cartItemId) {
    _repository.decrement(cartItemId);
    notifyListeners();
  }

  void clear() {
    _repository.clear();
    notifyListeners();
  }
}
