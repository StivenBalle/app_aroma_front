import 'package:equatable/equatable.dart';
import 'cart_item.dart';

enum OrderStatus { pending, processing, ready, delivered, cancelled }

class Order extends Equatable {
  final String id;
  final List<CartItem> items;
  final double total;
  final OrderStatus status;
  final DateTime createdAt;
  final String deliveryType;   // 'Domicilio' | 'Recoger en tienda'
  final String? deliveryAddress;
  final String estimatedTime;
  final String? couponCode;
  final double discount;
  final int pointsEarned;

  const Order({
    required this.id,
    required this.items,
    required this.total,
    required this.status,
    required this.createdAt,
    this.deliveryType = 'Recoger en tienda',
    this.deliveryAddress,
    this.estimatedTime = '15-20 min',
    this.couponCode,
    this.discount = 0,
    this.pointsEarned = 0,
  });

  String get statusLabel {
    switch (status) {
      case OrderStatus.pending:
        return 'Pendiente';
      case OrderStatus.processing:
        return 'En preparación';
      case OrderStatus.ready:
        return 'Listo';
      case OrderStatus.delivered:
        return 'Entregado';
      case OrderStatus.cancelled:
        return 'Cancelado';
    }
  }

  Order copyWith({OrderStatus? status}) {
    return Order(
      id: id,
      items: items,
      total: total,
      status: status ?? this.status,
      createdAt: createdAt,
      deliveryType: deliveryType,
      deliveryAddress: deliveryAddress,
      estimatedTime: estimatedTime,
      couponCode: couponCode,
      discount: discount,
      pointsEarned: pointsEarned,
    );
  }

  @override
  List<Object?> get props => [id];
}
