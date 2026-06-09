import '../../domain/entities/product.dart';
import '../../domain/entities/branch.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/user.dart';

class LocalDataSource {
  static List<Product> getProducts() => [
        const Product(
          id: '1',
          name: 'Cappuccino',
          description:
              'El cappuccino combina partes iguales de espresso y leche al vapor con leche espumada. El vaso de café es más pequeño que el latte, generalmente entre 150 y 180 ml. El tamaño de tu copa es muy importante para obtener el equilibrio correcto de sabor entre espresso y leche, o a menudo con una pizca de cacao en polvo o canela encima.',
          price: 6000.0,
          imageUrl: 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=400',
          category: ProductCategory.hotCoffee,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['150ml', '180ml', '250ml', '450ml'],
          isPopular: true,
        ),
        const Product(
          id: '2',
          name: 'Latte',
          description:
              'El café latte es una bebida suave y cremosa preparada con espresso y leche vaporizada. Su sabor es más suave que el cappuccino gracias a la mayor proporción de leche.',
          price: 6500.0,
          imageUrl: 'https://images.unsplash.com/photo-1561047029-3000c68339ca?w=400',
          category: ProductCategory.hotCoffee,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['180ml', '250ml', '350ml'],
          isPopular: true,
        ),
        const Product(
          id: '3',
          name: 'Americano',
          description:
              'El americano es un café espresso diluido con agua caliente, dando lugar a una bebida de sabor suave pero intenso, ideal para quienes prefieren un café menos concentrado.',
          price: 4500.0,
          imageUrl: 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=400',
          category: ProductCategory.hotCoffee,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['180ml', '250ml', '350ml'],
          isPopular: true,
        ),
        const Product(
          id: '4',
          name: 'Espresso',
          description:
              'El espresso es la base de todos los cafés. Intenso, concentrado y aromático, preparado con granos selectos de la serranía colombiana.',
          price: 3500.0,
          imageUrl: 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=400',
          category: ProductCategory.hotCoffee,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['60ml', '90ml'],
          isPopular: false,
        ),
        const Product(
          id: '5',
          name: 'Cold Brew',
          description:
              'Café preparado en frío durante 12 horas, resultando en una bebida suave, sin acidez y con un sabor profundo y chocolatoso.',
          price: 7000.0,
          imageUrl: 'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?w=400',
          category: ProductCategory.coldCoffee,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['250ml', '350ml', '500ml'],
          isPopular: true,
        ),
        const Product(
          id: '6',
          name: 'Frappé de Caramelo',
          description:
              'Deliciosa bebida fría de café con helado, jarabe de caramelo y crema batida. Perfecta para los días calurosos.',
          price: 8000.0,
          imageUrl: 'https://images.unsplash.com/photo-1627905646269-7f034dcc5738?w=400',
          category: ProductCategory.coldCoffee,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['350ml', '500ml'],
          isPopular: true,
        ),
        const Product(
          id: '7',
          name: 'Té de Hierbas',
          description:
              'Blend especial de hierbas serranas: manzanilla, muña y menta. Una infusión reconfortante con el aroma de la serranía.',
          price: 3000.0,
          imageUrl: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=400',
          category: ProductCategory.other,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['200ml', '300ml'],
          isPopular: false,
        ),
        const Product(
          id: '8',
          name: 'Chocolate Caliente',
          description:
              'Preparado con cacao orgánico y leche entera. Un clásico reconfortante para los días fríos de la serranía.',
          price: 5500.0,
          imageUrl: 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=400',
          category: ProductCategory.other,
          rating: 0.0,
          reviewCount: 0,
          sizes: ['200ml', '300ml', '400ml'],
          isPopular: false,
        ),
      ];

  static List<Branch> getBranches() => [
        const Branch(
          id: '1',
          name: 'Sucursal Centro',
          address: 'Calle Comercio #245, Zona Central',
          city: 'La Paz',
          phone: '+591 2-2345678',
          hours: 'Lun-Vie: 7:00 - 21:00 | Sáb-Dom: 8:00 - 22:00',
          latitude: -16.5000,
          longitude: -68.1500,
        ),
        const Branch(
          id: '2',
          name: 'Sucursal Miraflores',
          address: 'Av. Busch #1200, Miraflores',
          city: 'La Paz',
          phone: '+591 2-2456789',
          hours: 'Lun-Vie: 7:00 - 20:00 | Sáb: 8:00 - 21:00',
          latitude: -16.4850,
          longitude: -68.1300,
        ),
        const Branch(
          id: '3',
          name: 'Sucursal Calacoto',
          address: 'Calle 21 de Calacoto #500',
          city: 'La Paz',
          phone: '+591 2-2567890',
          hours: 'Lun-Dom: 8:00 - 22:00',
          latitude: -16.5300,
          longitude: -68.0700,
        ),
        const Branch(
          id: '4',
          name: 'Sucursal Cochabamba',
          address: 'Av. Heroínas #350, Centro',
          city: 'Cochabamba',
          phone: '+591 4-4234567',
          hours: 'Lun-Vie: 7:00 - 21:00 | Sáb-Dom: 8:00 - 22:00',
          latitude: -17.3895,
          longitude: -66.1568,
        ),
      ];

  static List<Order> getMockOrders() => [
        Order(
          id: 'ORD-001',
          items: [
            CartItem(
              id: 'ci-1',
              product: getProducts()[0],
              quantity: 2,
              selectedSize: '180ml',
            ),
            CartItem(
              id: 'ci-2',
              product: getProducts()[2],
              quantity: 1,
              selectedSize: '250ml',
            ),
          ],
          total: 400.0,
          status: OrderStatus.delivered,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        Order(
          id: 'ORD-002',
          items: [
            CartItem(
              id: 'ci-3',
              product: getProducts()[4],
              quantity: 1,
              selectedSize: '350ml',
            ),
          ],
          total: 120.0,
          status: OrderStatus.delivered,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
        Order(
          id: 'ORD-003',
          items: [
            CartItem(
              id: 'ci-4',
              product: getProducts()[1],
              quantity: 3,
              selectedSize: '250ml',
            ),
          ],
          total: 390.0,
          status: OrderStatus.processing,
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ];

  static User getMockUser() => const User(
        id: 'user-1',
        name: 'Vinod Rathod',
        email: 'vinod@aromaserranía.com',
        phone: '+591 71234567',
      );
}
