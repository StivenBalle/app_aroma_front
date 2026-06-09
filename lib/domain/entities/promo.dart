import 'product.dart';

class Promo {
  final String id;
  final Product product;
  final double discountPercent; // ej: 20.0 = 20%
  final String tag;             // ej: "Oferta del día", "2x1"
  final DateTime validUntil;

  const Promo({
    required this.id,
    required this.product,
    required this.discountPercent,
    required this.tag,
    required this.validUntil,
  });

  double get originalPrice => product.price;
  double get discountedPrice => product.price * (1 - discountPercent / 100);

  double get saving => originalPrice - discountedPrice;
}
