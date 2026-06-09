import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/repositories/order_repository.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/cart_item.dart';
import 'notifications_provider.dart';

class OrderProvider extends ChangeNotifier {
  final OrderRepository _repository;

  OrderProvider(this._repository);

  List<Order> _orders  = [];
  bool        _loading = false;
  String?     _error;

  Timer?                  _pollTimer;
  NotificationsProvider?  _notificationsProvider;

  List<Order> get orders  => List.unmodifiable(_orders);
  bool        get loading => _loading;
  String?     get error   => _error;

  Order? get activeOrder {
    try {
      return _orders.firstWhere(
        (o) =>
            o.status == OrderStatus.pending ||
            o.status == OrderStatus.processing ||
            o.status == OrderStatus.ready,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Polling en tiempo real (cada 30 s) ─────────────────────────────────────
  void startPolling(NotificationsProvider notifs) {
    _notificationsProvider = notifs;
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _poll());
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _poll() async {
    final previousStatuses = {for (final o in _orders) o.id: o.status};
    try {
      final fresh = await _repository.fetchMyOrders();
      for (final order in fresh) {
        final prev = previousStatuses[order.id];
        if (prev != null && prev != order.status) {
          _notificationsProvider?.addStatusChangeNotification(order.id, order.status);
        }
      }
      _orders = fresh;
      notifyListeners();
    } catch (_) {}
  }

  // ── Cargar pedidos desde el API ────────────────────────────────────────────
  Future<void> fetchOrders() async {
    _loading = true;
    _error   = null;
    notifyListeners();
    try {
      _orders = await _repository.fetchMyOrders();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ── Refrescar silenciosamente (para botón actualizar) ─────────────────────
  Future<void> silentRefresh() async {
    try {
      final previousStatuses = {for (final o in _orders) o.id: o.status};
      final fresh = await _repository.fetchMyOrders();
      for (final order in fresh) {
        final prev = previousStatuses[order.id];
        if (prev != null && prev != order.status) {
          _notificationsProvider?.addStatusChangeNotification(order.id, order.status);
        }
      }
      _orders = fresh;
      notifyListeners();
    } catch (_) {}
  }

  // ── Crear pedido ───────────────────────────────────────────────────────────
  Future<Order?> placeOrder({
    required List<CartItem> items,
    required String deliveryType,
    String? deliveryAddress,
    String? couponCode,
  }) async {
    _loading = true;
    _error   = null;
    notifyListeners();
    try {
      final order = await _repository.createOrder(
        items: items,
        deliveryType: deliveryType,
        deliveryAddress: deliveryAddress,
        couponCode: couponCode,
      );
      _orders.insert(0, order);
      _loading = false;
      notifyListeners();
      return order;
    } catch (e) {
      _error   = e.toString();
      _loading = false;
      notifyListeners();
      return null;
    }
  }

  // ── Actualizar estado localmente ───────────────────────────────────────────
  void updateStatus(String orderId, OrderStatus status) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(status: status);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
