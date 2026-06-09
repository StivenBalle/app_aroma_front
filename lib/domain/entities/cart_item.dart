import 'package:equatable/equatable.dart';
import 'product.dart';

// Precio por shot extra en COP
const double kExtraShotPrice = 1500.0;

class CartItem extends Equatable {
  final String id;
  final Product product;
  final int quantity;
  final String selectedSize;
  final String? milkType;
  final String? sugarLevel;
  final int extraShots;
  final String? notes;
  // Precio unitario efectivo (puede diferir del precio base por descuentos de promo o tamaño)
  final double unitPrice;

  CartItem({
    required this.id,
    required this.product,
    required this.quantity,
    required this.selectedSize,
    this.milkType,
    this.sugarLevel,
    this.extraShots = 0,
    this.notes,
    double? unitPrice,
  }) : unitPrice = unitPrice ?? product.price;

  double get subtotal => (unitPrice + extraShots * kExtraShotPrice) * quantity;

  bool get hasCustomization =>
      milkType != null || sugarLevel != null || extraShots > 0 || (notes != null && notes!.isNotEmpty);

  String get customizationSummary {
    final parts = <String>[];
    if (milkType != null) parts.add(milkType!);
    if (sugarLevel != null) parts.add(sugarLevel!);
    if (extraShots > 0) parts.add('+$extraShots shot${extraShots > 1 ? "s" : ""}');
    if (notes != null && notes!.isNotEmpty) parts.add(notes!);
    return parts.join(' · ');
  }

  CartItem copyWith({
    int? quantity,
    String? selectedSize,
    String? milkType,
    String? sugarLevel,
    int? extraShots,
    String? notes,
    double? unitPrice,
  }) {
    return CartItem(
      id: id,
      product: product,
      quantity: quantity ?? this.quantity,
      selectedSize: selectedSize ?? this.selectedSize,
      milkType: milkType ?? this.milkType,
      sugarLevel: sugarLevel ?? this.sugarLevel,
      extraShots: extraShots ?? this.extraShots,
      notes: notes ?? this.notes,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }

  @override
  List<Object?> get props => [id];
}
