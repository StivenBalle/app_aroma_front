import '../../domain/entities/promo.dart';
import 'local_data_source.dart';

class PromoDataSource {
  static List<Promo> getPromos() {
    final products = LocalDataSource.getProducts();
    final now = DateTime.now();

    return [
      Promo(
        id: 'promo-1',
        product: products[0], // Cappuccino
        discountPercent: 25,
        tag: 'Oferta del día',
        validUntil: now.add(const Duration(hours: 8)),
      ),
      Promo(
        id: 'promo-2',
        product: products[4], // Cold Brew
        discountPercent: 15,
        tag: 'Viernes frío',
        validUntil: now.add(const Duration(hours: 24)),
      ),
      Promo(
        id: 'promo-3',
        product: products[5], // Frappé
        discountPercent: 30,
        tag: '2×1',
        validUntil: now.add(const Duration(hours: 6)),
      ),
      Promo(
        id: 'promo-4',
        product: products[1], // Latte
        discountPercent: 20,
        tag: 'Happy hour',
        validUntil: now.add(const Duration(hours: 3)),
      ),
      Promo(
        id: 'promo-5',
        product: products[7], // Chocolate
        discountPercent: 10,
        tag: 'Fin de semana',
        validUntil: now.add(const Duration(hours: 48)),
      ),
      Promo(
        id: 'promo-6',
        product: products[2], // Americano
        discountPercent: 20,
        tag: 'Madrugadores',
        validUntil: now.add(const Duration(hours: 4)),
      ),
    ];
  }
}
