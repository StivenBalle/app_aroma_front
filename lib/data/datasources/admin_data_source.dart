import '../../domain/entities/user.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/product.dart';
import 'local_data_source.dart';

class AdminDataSource {
  // ── Usuarios mock ────────────────────────────────────────────────────────
  static List<User> getUsers() => [
        const User(
            id: 'user-001',
            name: 'Usuario Demo',
            email: 'user123',
            phone: '+57 310 000 0001',
            role: UserRole.user,
            status: UserStatus.active),
        const User(
            id: 'user-002',
            name: 'María García',
            email: 'maria@correo.com',
            phone: '+57 311 111 1111',
            role: UserRole.user,
            status: UserStatus.active),
        const User(
            id: 'user-003',
            name: 'Carlos López',
            email: 'carlos@correo.com',
            phone: '+57 312 222 2222',
            role: UserRole.user,
            status: UserStatus.blocked),
        const User(
            id: 'user-004',
            name: 'Ana Martínez',
            email: 'ana@correo.com',
            phone: '+57 313 333 3333',
            role: UserRole.user,
            status: UserStatus.active),
        const User(
            id: 'user-005',
            name: 'Jorge Pérez',
            email: 'jorge@correo.com',
            role: UserRole.user,
            status: UserStatus.active),
      ];

  // ── Pedidos mock (más variados) ──────────────────────────────────────────
  static List<Order> getAllOrders() {
    final products = LocalDataSource.getProducts();
    return [
      Order(
        id: 'ORD-001',
        items: [
          CartItem(
              id: 'ci-1',
              product: products[0],
              quantity: 2,
              selectedSize: '180ml'),
          CartItem(
              id: 'ci-2',
              product: products[2],
              quantity: 1,
              selectedSize: '250ml'),
        ],
        total: 400000,
        status: OrderStatus.delivered,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        deliveryAddress: 'Calle 5 #10-20, Aguachica',
      ),
      Order(
        id: 'ORD-002',
        items: [
          CartItem(
              id: 'ci-3',
              product: products[4],
              quantity: 1,
              selectedSize: '350ml'),
        ],
        total: 120000,
        status: OrderStatus.delivered,
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      Order(
        id: 'ORD-003',
        items: [
          CartItem(
              id: 'ci-4',
              product: products[1],
              quantity: 3,
              selectedSize: '250ml'),
        ],
        total: 390000,
        status: OrderStatus.processing,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      Order(
        id: 'ORD-004',
        items: [
          CartItem(
              id: 'ci-5',
              product: products[5],
              quantity: 2,
              selectedSize: '350ml'),
        ],
        total: 320000,
        status: OrderStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      Order(
        id: 'ORD-005',
        items: [
          CartItem(
              id: 'ci-6',
              product: products[3],
              quantity: 1,
              selectedSize: '60ml'),
          CartItem(
              id: 'ci-7',
              product: products[7],
              quantity: 2,
              selectedSize: '300ml'),
        ],
        total: 300000,
        status: OrderStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
      ),
      Order(
        id: 'ORD-006',
        items: [
          CartItem(
              id: 'ci-8',
              product: products[6],
              quantity: 4,
              selectedSize: '200ml'),
        ],
        total: 280000,
        status: OrderStatus.delivered,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
    ];
  }

  // ── Ventas por mes (últimos 6 meses) ─────────────────────────────────────
  static List<Map<String, dynamic>> getMonthlySales() => [
        {'month': 'Ene', 'sales': 1850000.0, 'orders': 18},
        {'month': 'Feb', 'sales': 2100000.0, 'orders': 22},
        {'month': 'Mar', 'sales': 1750000.0, 'orders': 16},
        {'month': 'Abr', 'sales': 2400000.0, 'orders': 27},
        {'month': 'May', 'sales': 2900000.0, 'orders': 31},
        {'month': 'Jun', 'sales': 3200000.0, 'orders': 35},
      ];

  static double get annualSales =>
      getMonthlySales().fold(0, (s, m) => s + (m['sales'] as double));

  static int get annualOrders =>
      getMonthlySales().fold(0, (s, m) => s + (m['orders'] as int));
}
