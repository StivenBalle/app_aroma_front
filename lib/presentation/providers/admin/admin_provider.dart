import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../data/datasources/local_data_source.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../domain/entities/cart_item.dart';
import '../../../domain/entities/product.dart' hide ProductCategory;
import '../../../domain/entities/product.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/entities/order.dart';

// ── Modelo de notificación admin ──────────────────────────────────────────────
class AdminNotification {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  bool read;

  AdminNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
  });
}

class AdminProvider extends ChangeNotifier {
  // Datos reales — vacíos al inicio
  List<User>    _users    = [];
  List<Order>   _orders   = [];
  List<Product> _products = [];
  final Map<String, int> _stock = {};
  final List<AdminNotification> _notifications = [];

  AdminProvider();

  bool   _dataLoaded = false;
  bool   _loading    = false;
  Timer? _pollTimer;
  ApiClient? _api;

  bool get dataLoaded => _dataLoaded;
  bool get loading    => _loading;

  /// Carga pedidos y usuarios reales desde el API.
  Future<void> loadAdminData(ApiClient api) async {
    _api     = api;
    _loading = true;
    notifyListeners();
    try {
      final previousOrderIds = {for (final o in _orders) o.id};

      // ── Pedidos ─────────────────────────────────────────────────────────────
      final ordersResp = await api.get(ApiEndpoints.adminOrders);
      final ordersJson = ordersResp.data['data'] as List? ?? [];
      final freshOrders = ordersJson
          .map((j) => _mapOrder(j as Map<String, dynamic>))
          .toList();

      // Detectar nuevos pedidos para notificar al admin
      if (_dataLoaded) {
        for (final o in freshOrders) {
          if (!previousOrderIds.contains(o.id)) {
            _notifications.insert(0, AdminNotification(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              title: 'Nuevo pedido recibido',
              body: '#${o.id.length > 8 ? o.id.substring(0, 8).toUpperCase() : o.id}'
                  ' · ${o.items.length} producto(s)'
                  ' · \$${o.total.toStringAsFixed(0)}'
                  ' · ${o.deliveryType}',
              createdAt: DateTime.now(),
            ));
          }
        }
      }

      _orders = freshOrders;

      // ── Usuarios ────────────────────────────────────────────────────────────
      final usersResp = await api.get(ApiEndpoints.adminUsers);
      final usersJson = usersResp.data['data'] as List? ?? [];
      _users = usersJson
          .map((j) => AuthRepository.parseUser(j as Map<String, dynamic>))
          .toList();

      _dataLoaded = true;
    } catch (_) {
      // Si falla, se mantienen los datos actuales
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ── Polling de pedidos para el admin (cada 30 s) ───────────────────────────
  void startAdminPolling(ApiClient api) {
    _api = api;
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      loadAdminData(api);
    });
  }

  void stopAdminPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  // ── Actualizar estado en el API y luego en memoria ─────────────────────────
  Future<bool> updateOrderStatusApi(
      ApiClient api, String orderId, OrderStatus status) async {
    try {
      await api.patch(
        ApiEndpoints.orderStatus(orderId),
        data: {'status': _statusToString(status)},
      );
      updateOrderStatus(orderId, status);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> cancelOrderApi(ApiClient api, String orderId) =>
      updateOrderStatusApi(api, orderId, OrderStatus.cancelled);

  static String _statusToString(OrderStatus s) {
    switch (s) {
      case OrderStatus.processing: return 'PROCESSING';
      case OrderStatus.ready:      return 'READY';
      case OrderStatus.delivered:  return 'DELIVERED';
      case OrderStatus.cancelled:  return 'CANCELLED';
      default:                     return 'PENDING';
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  // ── Mapper: JSON del API → Order ──────────────────────────────────────────
  static Order _mapOrder(Map<String, dynamic> j) {
    final itemsList = (j['items'] as List? ?? [])
        .map((i) => _mapCartItem(i as Map<String, dynamic>))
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

  static CartItem _mapCartItem(Map<String, dynamic> j) {
    final prod = j['product'] as Map<String, dynamic>? ?? {};
    return CartItem(
      id: j['id'] as String,
      product: Product(
        id: prod['id'] as String? ?? '',
        name: prod['name'] as String? ?? '',
        description: '',
        price: (j['subtotal'] as num).toDouble() /
            ((j['quantity'] as num).toInt()),
        imageUrl: prod['imageUrl'] as String? ?? '',
        category: ProductCategory.other,
        rating: 0, reviewCount: 0,
        sizes: [j['selectedSize'] as String? ?? ''],
      ),
      quantity: (j['quantity'] as num).toInt(),
      selectedSize: j['selectedSize'] as String? ?? '',
      milkType: j['milkType'] as String?,
      sugarLevel: j['sugarLevel'] as String?,
      extraShots: (j['extraShots'] as num?)?.toInt() ?? 0,
      notes: j['notes'] as String?,
    );
  }

  static OrderStatus _mapStatus(String raw) {
    switch (raw) {
      case 'PROCESSING': return OrderStatus.processing;
      case 'READY': return OrderStatus.ready;
      case 'DELIVERED': return OrderStatus.delivered;
      case 'CANCELLED': return OrderStatus.cancelled;
      default: return OrderStatus.pending;
    }
  }

  /// Sincroniza la lista de productos con los datos reales del API.
  /// Llamar desde AdminProductsScreen al inicializarse.
  void syncProducts(List<Product> products) {
    _products = [...products];
    for (final p in _products) {
      // Solo actualiza si no hay un valor local previo
      if (!_stock.containsKey(p.id)) {
        _stock[p.id] = p.stock;
      }
    }
    notifyListeners();
  }

  // ── Getters ───────────────────────────────────────────────────────────────
  List<User>            get users           => List.unmodifiable(_users);
  List<Product>         get products        => List.unmodifiable(_products);
  List<AdminNotification> get adminNotifications => List.unmodifiable(_notifications);
  int get unreadAdminNotifs => _notifications.where((n) => !n.read).length;

  // ── Pedidos por estado ────────────────────────────────────────────────────
  List<Order> get newOrders        => _orders.where((o) => o.status == OrderStatus.pending).toList();
  List<Order> get processingOrders => _orders.where((o) => o.status == OrderStatus.processing).toList();
  List<Order> get readyOrders      => _orders.where((o) => o.status == OrderStatus.ready).toList();
  List<Order> get deliveredOrders  => _orders.where((o) => o.status == OrderStatus.delivered).toList();
  List<Order> get cancelledOrders  => _orders.where((o) => o.status == OrderStatus.cancelled).toList();
  List<Order> get allOrders        => List.unmodifiable(_orders);
  int get pendingCount             => newOrders.length + processingOrders.length + readyOrders.length;

  // ── KPIs ─────────────────────────────────────────────────────────────────
  int    get totalUsers    => _users.length;
  int    get activeUsers   => _users.where((u) => u.status == UserStatus.active).length;
  int    get totalProducts => _products.length;

  /// Total de ventas de hoy (todos los pedidos del día, sin importar el estado).
  double get todaySales {
    final today = DateTime.now();
    return _orders
        .where((o) =>
            o.createdAt.day   == today.day &&
            o.createdAt.month == today.month &&
            o.createdAt.year  == today.year &&
            o.status != OrderStatus.cancelled)
        .fold(0.0, (s, o) => s + o.total);
  }

  // Gráfica de ventas — basada en pedidos reales del mes
  List<Map<String, dynamic>> get monthlySales {
    final now = DateTime.now();
    final months = ['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];
    return List.generate(6, (i) {
      final month = DateTime(now.year, now.month - (5 - i));
      final sales = _orders
          .where((o) =>
              o.createdAt.month == month.month &&
              o.createdAt.year == month.year &&
              o.status == OrderStatus.delivered)
          .fold(0.0, (s, o) => s + o.total);
      return {'month': months[month.month - 1], 'sales': sales, 'orders': 0};
    });
  }

  double get annualSales =>
      _orders.where((o) => o.status == OrderStatus.delivered).fold(0.0, (s, o) => s + o.total);
  int get annualOrders => _orders.where((o) => o.status == OrderStatus.delivered).length;

  int getStock(String productId) {
    if (_stock.containsKey(productId)) return _stock[productId]!;
    // Fallback al stock del producto si está cargado
    try {
      return _products.firstWhere((p) => p.id == productId).stock;
    } catch (_) {
      return 0;
    }
  }

  // ── Notificaciones ─────────────────────────────────────────────────────────
  void markAllAdminNotifsRead() {
    for (final n in _notifications) { n.read = true; }
    notifyListeners();
  }

  // ── Recibir pedido de usuario ──────────────────────────────────────────────
  void receiveOrder(Order order) {
    _orders = [order, ..._orders];
    _notifications.insert(0, AdminNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: '🛎️ Nuevo pedido recibido',
      body: '#${order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id} · ${order.items.length} producto(s) · COP ${order.total.toStringAsFixed(0)} · ${order.deliveryType}',
      createdAt: DateTime.now(),
    ));
    notifyListeners();
  }

  // ── Usuarios ───────────────────────────────────────────────────────────────
  void addUser(User user) {
    _users = [..._users, user];
    notifyListeners();
  }

  void toggleUserBlock(String userId) {
    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx == -1) return;
    _users[idx] = _users[idx].copyWith(
      status: _users[idx].isBlocked ? UserStatus.active : UserStatus.blocked,
    );
    notifyListeners();
  }

  void toggleUserRole(String userId) {
    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx == -1) return;
    final u = _users[idx];
    _users[idx] = User(
      id: u.id, name: u.name, email: u.email, phone: u.phone,
      avatarUrl: u.avatarUrl,
      role: u.isAdmin ? UserRole.user : UserRole.admin,
      status: u.status,
    );
    notifyListeners();
  }

  void deleteUser(String userId) {
    _users.removeWhere((u) => u.id == userId);
    notifyListeners();
  }

  // ── Pedidos ────────────────────────────────────────────────────────────────
  void updateOrderStatus(String orderId, OrderStatus status) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    _orders[idx] = _orders[idx].copyWith(status: status);
    notifyListeners();
  }

  void cancelOrder(String orderId) => updateOrderStatus(orderId, OrderStatus.cancelled);

  // ── Productos ──────────────────────────────────────────────────────────────
  void setStock(String productId, int value) {
    _stock[productId] = value.clamp(0, 999);
    notifyListeners();
  }

  void incrementStock(String productId) {
    _stock[productId] = (_stock[productId] ?? 0) + 1;
    notifyListeners();
  }

  void decrementStock(String productId) {
    final current = _stock[productId] ?? 0;
    if (current > 0) {
      _stock[productId] = current - 1;
      notifyListeners();
    }
  }

  void addProduct(Product product) {
    _products = [..._products, product];
    _stock[product.id] = 10;
    notifyListeners();
  }

  void editProduct(Product updated) {
    final idx = _products.indexWhere((p) => p.id == updated.id);
    if (idx == -1) return;
    _products = [..._products]..[idx] = updated;
    notifyListeners();
  }

  void removeProduct(String productId) {
    _products = _products.where((p) => p.id != productId).toList();
    _stock.remove(productId);
    notifyListeners();
  }
}
