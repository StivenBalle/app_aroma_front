import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/product.dart';

class OrderRepository {
  final ApiClient _api;

  OrderRepository(this._api);

  // ── Crear pedido ───────────────────────────────────────────────────────────
  Future<Order> createOrder({
    required List<CartItem> items,
    required String deliveryType,
    String? deliveryAddress,
    String? couponCode,
  }) async {
    try {
      final itemsPayload = items.map((i) => {
        'productId': i.product.id,
        'quantity': i.quantity,
        'selectedSize': i.selectedSize,
        if (i.milkType != null)   'milkType': i.milkType,
        if (i.sugarLevel != null) 'sugarLevel': i.sugarLevel,
        if (i.extraShots > 0)    'extraShots': i.extraShots,
        if (i.notes != null)     'notes': i.notes,
      }).toList();

      final res = await _api.post(ApiEndpoints.orders, data: {
        'items': itemsPayload,
        'deliveryType': deliveryType,
        if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
        if (couponCode != null)      'couponCode': couponCode,
      });

      return _mapOrder(res.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.message ?? 'Error al crear el pedido';
    }
  }

  // ── Mis pedidos ────────────────────────────────────────────────────────────
  Future<List<Order>> fetchMyOrders() async {
    try {
      final res = await _api.get(ApiEndpoints.myOrders);
      return (res.data['data'] as List)
          .map((j) => _mapOrder(j as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw e.message ?? 'Error al cargar pedidos';
    }
  }

  // ── Mapear JSON → Order ───────────────────────────────────────────────────
  static Order _mapOrder(Map<String, dynamic> j) {
    final itemsList = (j['items'] as List? ?? [])
        .map((i) => _mapItem(i as Map<String, dynamic>))
        .toList();

    return Order(
      id: j['id'] as String,
      items: itemsList,
      total: (j['total'] as num).toDouble(),
      status: _mapStatus(j['status'] as String),
      createdAt: DateTime.parse(j['createdAt'] as String),
      deliveryType: j['deliveryType'] as String? ?? 'Recoger en tienda',
      deliveryAddress: j['deliveryAddress'] as String?,
      estimatedTime: j['estimatedTime'] as String? ?? '15-20 min',
      couponCode: j['couponCode'] as String?,
      discount: (j['discount'] as num?)?.toDouble() ?? 0,
      pointsEarned: (j['pointsEarned'] as num?)?.toInt() ?? 0,
    );
  }

  static CartItem _mapItem(Map<String, dynamic> j) {
    final prod = j['product'] as Map<String, dynamic>;
    return CartItem(
      id: j['id'] as String,
      product: Product(
        id: prod['id'] as String,
        name: prod['name'] as String,
        description: '',
        price: (j['subtotal'] as num).toDouble() / ((j['quantity'] as num).toInt()),
        imageUrl: prod['imageUrl'] as String? ?? '',
        category: ProductCategory.other,
        rating: 0,
        reviewCount: 0,
        sizes: [j['selectedSize'] as String],
      ),
      quantity: (j['quantity'] as num).toInt(),
      selectedSize: j['selectedSize'] as String,
      milkType: j['milkType'] as String?,
      sugarLevel: j['sugarLevel'] as String?,
      extraShots: (j['extraShots'] as num?)?.toInt() ?? 0,
      notes: j['notes'] as String?,
    );
  }

  static OrderStatus _mapStatus(String raw) {
    switch (raw) {
      case 'PROCESSING': return OrderStatus.processing;
      case 'READY':      return OrderStatus.ready;
      case 'DELIVERED':  return OrderStatus.delivered;
      case 'CANCELLED':  return OrderStatus.cancelled;
      default:           return OrderStatus.pending;
    }
  }
}
