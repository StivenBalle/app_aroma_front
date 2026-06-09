import 'package:uuid/uuid.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/product.dart';

class CartRepository {
  final List<CartItem> _items = [];
  final _uuid = const Uuid();

  List<CartItem> getItems() => List.unmodifiable(_items);

  void addItem(
    Product product,
    String size, {
    double? unitPrice,
    String? milkType,
    String? sugarLevel,
    int extraShots = 0,
    String? notes,
  }) {
    final hasCustom = milkType != null ||
        sugarLevel != null ||
        extraShots > 0 ||
        (notes != null && notes.isNotEmpty);

    if (!hasCustom) {
      final idx = _items.indexWhere(
        (i) =>
            i.product.id == product.id &&
            i.selectedSize == size &&
            i.unitPrice == (unitPrice ?? product.price) &&
            !i.hasCustomization,
      );
      if (idx != -1) {
        _items[idx] = _items[idx].copyWith(quantity: _items[idx].quantity + 1);
        return;
      }
    }

    _items.add(CartItem(
      id: _uuid.v4(),
      product: product,
      quantity: 1,
      selectedSize: size,
      unitPrice: unitPrice,
      milkType: milkType,
      sugarLevel: sugarLevel,
      extraShots: extraShots,
      notes: notes?.isEmpty == true ? null : notes,
    ));
  }

  void removeItem(String cartItemId) =>
      _items.removeWhere((i) => i.id == cartItemId);

  void increment(String cartItemId, {int maxQuantity = 99}) {
    final idx = _items.indexWhere((i) => i.id == cartItemId);
    if (idx != -1 && _items[idx].quantity < maxQuantity) {
      _items[idx] = _items[idx].copyWith(quantity: _items[idx].quantity + 1);
    }
  }

  void decrement(String cartItemId) {
    final idx = _items.indexWhere((i) => i.id == cartItemId);
    if (idx != -1 && _items[idx].quantity > 1) {
      _items[idx] = _items[idx].copyWith(quantity: _items[idx].quantity - 1);
    }
  }

  void clear() => _items.clear();

  double get total =>
      _items.fold(0.0, (sum, item) => sum + item.subtotal);

  int get itemCount =>
      _items.fold(0, (sum, item) => sum + item.quantity);
}
