import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import 'package:flutter/services.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../../domain/entities/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/address_provider.dart';
import '../../providers/loyalty_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/common/app_logo.dart';
import '../../widgets/home/category_chip.dart';
import '../../widgets/home/popular_product_card.dart';
import '../../widgets/home/product_card.dart';
import '../../widgets/common/smart_dots_indicator.dart';
import '../../widgets/home/promo_carousel.dart';
import '../../../core/utils/price_formatter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _promoRefreshKey = 0;
  bool _birthdayChecked = false;   // evita mostrar el banner más de una vez

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<ProductProvider>().forceRefresh();
      context.read<OrderProvider>().silentRefresh();
      setState(() => _promoRefreshKey++);
    }
  }

  Future<void> _loadData() async {
    final user          = context.read<AuthProvider>().user;
    final orderProvider = context.read<OrderProvider>();
    final notifProvider = context.read<NotificationsProvider>();
    final favsProvider  = context.read<FavoritesProvider>();

    // Inicializar caché con clave del usuario actual
    if (user != null) {
      await notifProvider.init(user.id);
      await favsProvider.init(user.id);
      context.read<LoyaltyProvider>().setPoints(user.loyaltyPoints);

      // Comprobar si hoy es su cumpleaños (solo una vez por sesión)
      if (!_birthdayChecked) {
        _birthdayChecked = true;
        await _checkBirthdayCoupon();
      }
    }

    context.read<ProductProvider>().loadProducts();
    orderProvider.fetchOrders().then((_) {
      orderProvider.startPolling(notifProvider);
    });
    context.read<AddressProvider>().load();
  }

  Future<void> _checkBirthdayCoupon() async {
    // El servidor valida si hoy es el cumpleaños.
    // Si no lo es → lanza 400 → catch silencioso. Si lo es → muestra el cupón.
    try {
      final api  = context.read<ApiClient>();
      final resp = await api.get(ApiEndpoints.birthdayCoupon);

      // La respuesta puede venir como { coupon: {...} } o directamente el cupón
      final raw  = resp.data['data'];
      Map<String, dynamic> couponMap;
      if (raw is Map<String, dynamic>) {
        couponMap = (raw['coupon'] as Map<String, dynamic>?) ?? raw;
      } else {
        return;
      }

      final code = couponMap['code'] as String? ?? '';
      final pct  = (couponMap['discountPercent'] as num?)?.toInt() ?? 20;

      if (!mounted || code.isEmpty) return;

      // Solo añadir la notificación una vez (evitar duplicados si ya existe)
      final notifs = context.read<NotificationsProvider>();
      final yaNotificado = notifs.all.any((n) => n.body.contains(code));
      if (!yaNotificado) {
        notifs.addNotification(
          '🎂 ¡Feliz cumpleaños!',
          'Tu regalo: $pct% de descuento hoy. Código: $code',
        );
      }

      // Mostrar el banner de bienvenida
      if (mounted) _showBirthdayBanner(code, pct);
    } catch (_) {
      // No es su cumpleaños o no tiene fecha registrada → silencio
    }
  }

  void _showBirthdayBanner(String code, int pct) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎂', style: TextStyle(fontSize: 52)),
            const SizedBox(height: 12),
            Text('¡Feliz cumpleaños!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            Text(
              'Aroma de la Serranía te regala un $pct% de descuento en tu pedido de hoy.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.5),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Text('Tu código de descuento',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(code,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Código copiado al portapapeles'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy, color: Colors.white70, size: 13),
                        SizedBox(width: 4),
                        Text('Toca para copiar',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.espresso,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('¡Gracias! 🎉',
                  style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onRefresh() async {
    await context.read<ProductProvider>().forceRefresh();
    context.read<OrderProvider>().silentRefresh();
    setState(() => _promoRefreshKey++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const _HomeHeader(),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.gold,
              onRefresh: _onRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    const _SearchBar(),
                    const SizedBox(height: 24),
                    // ── Promociones ─────────────────────────────────────
                    // La key cambia en cada refresh para recargar las promos
                    PromoCarousel(key: ValueKey(_promoRefreshKey)),
                    const SizedBox(height: 28),
                    // ── Catálogo ────────────────────────────────────────
                    const _SectionTitle(title: AppStrings.grabYourCoffee),
                    const SizedBox(height: 14),
                    const _CategoryRow(),
                    const SizedBox(height: 16),
                    const _ProductGrid(),
                    const SizedBox(height: 28),
                    const _PopularSection(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const _BottomNav(),
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final notifs = context.watch<NotificationsProvider>();

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D0B09), AppColors.espresso],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Row(
            children: [
              // Logo / avatar → perfil
              GestureDetector(
                onTap: () => context.push(AppRoutes.profile),
                child: AppLogo(
                  size: 42,
                  borderWidth: 1.5,
                  borderColor: AppColors.gold.withOpacity(0.5),
                  padding: 2,
                ),
              ),
              const SizedBox(width: 12),
              // Saludo
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hola, ${user?.name.split(' ').first ?? 'Bienvenido'} ☕',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      AppStrings.appTagline,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.goldLight.withOpacity(0.7),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              // 🔔 Notificaciones (reemplaza el carrito)
              GestureDetector(
                onTap: () => context.push(AppRoutes.notifications),
                child: Stack(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.espressoMedium,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.gold.withOpacity(0.3), width: 1),
                      ),
                      child: const Icon(
                        Icons.notifications_outlined,
                        color: AppColors.goldLight,
                        size: 20,
                      ),
                    ),
                    // Badge de no leídas
                    if (notifs.unreadCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            gradient: AppColors.goldGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${notifs.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── SearchBar ────────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ProductProvider>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: provider.search,
              decoration: InputDecoration(
                hintText: AppStrings.searchHint,
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppColors.textHint, size: 22),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.gold, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _FilterSheet.show(context, provider),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.gold.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3))
                ],
              ),
              child: const Icon(Icons.tune_rounded,
                  color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final ProductProvider provider;
  const _FilterSheet({required this.provider});

  static void show(BuildContext context, ProductProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(provider: provider),
    );
  }

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  String _sort = 'Relevancia';
  RangeValues _priceRange = const RangeValues(0, 10000);
  static const _sorts = ['Relevancia', 'Precio: menor', 'Precio: mayor', 'Mejor calificados'];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Filtros',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 18)),
              TextButton(
                onPressed: () {
                  setState(() {
                    _sort = 'Relevancia';
                    _priceRange = const RangeValues(0, 10000);
                  });
                  widget.provider.clearFilter();
                },
                child: const Text('Limpiar',
                    style: TextStyle(color: AppColors.gold)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Ordenar por',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _sorts.map((s) {
              final sel = _sort == s;
              return GestureDetector(
                onTap: () => setState(() => _sort = s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: sel ? AppColors.goldGradient : null,
                    color: sel ? null : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                    border: sel ? null : Border.all(color: AppColors.divider),
                  ),
                  child: Text(s,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              sel ? FontWeight.w700 : FontWeight.w400,
                          color: sel ? Colors.white : AppColors.textSecondary)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Rango de precio',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              Text(
                '${PriceFormatter.number(_priceRange.start)} – ${PriceFormatter.number(_priceRange.end)}',
                style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w600,
                    fontSize: 13),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppColors.gold,
              inactiveTrackColor: AppColors.divider,
              thumbColor: AppColors.gold,
              overlayColor: AppColors.gold.withOpacity(0.15),
              valueIndicatorColor: AppColors.espresso,
            ),
            child: RangeSlider(
              values: _priceRange,
              min: 0,
              max: 10000,
              divisions: 20,
              labels: RangeLabels(
                  PriceFormatter.number(_priceRange.start),
                  PriceFormatter.number(_priceRange.end)),
              onChanged: (v) => setState(() => _priceRange = v),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ElevatedButton(
                onPressed: () {
                  widget.provider.applyFilter(
                    sort: _sort,
                    minPrice: _priceRange.start,
                    maxPrice: _priceRange.end,
                  );
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Aplicar filtros',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section title ────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const _SectionTitle({required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action!,
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.gold,
                      fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

// ── Categories ───────────────────────────────────────────────────────────────

class _CategoryRow extends StatelessWidget {
  const _CategoryRow();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final categories = [
      (ProductCategory.hotCoffee, AppStrings.hotCoffee),
      (ProductCategory.coldCoffee, AppStrings.coldCoffee),
      (ProductCategory.other, AppStrings.others),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: categories.map((c) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CategoryChip(
              label: c.$2,
              selected: provider.selectedCategory == c.$1,
              onTap: () => provider.selectCategory(c.$1),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Product grid ─────────────────────────────────────────────────────────────

class _ProductGrid extends StatefulWidget {
  const _ProductGrid();

  @override
  State<_ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends State<_ProductGrid> {
  late final ScrollController _scrollCtrl;
  double _scrollOffset = 0;

  // Ancho aprox de cada card + separador para calcular el "page" virtual
  static const double _cardWidth = 160 + 14;

  @override
  void initState() {
    super.initState();
    _scrollCtrl = ScrollController();
    _scrollCtrl.addListener(() {
      if (mounted) setState(() => _scrollOffset = _scrollCtrl.offset);
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider  = context.watch<ProductProvider>();
    final products  = provider.filtered;

    if (provider.loading && products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }

    if (provider.error != null && products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded,
                  size: 48, color: AppColors.textHint),
              const SizedBox(height: 12),
              Text(provider.error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textHint)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => provider.loadProducts(),
                child: const Text('Reintentar',
                    style: TextStyle(color: AppColors.gold)),
              ),
            ],
          ),
        ),
      );
    }

    if (products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Text('No hay productos disponibles',
              style: TextStyle(color: AppColors.textHint)),
        ),
      );
    }

    // "página" virtual basada en el scroll
    final double currentPage = (_scrollOffset / _cardWidth).clamp(0.0, (products.length - 1).toDouble());

    return Column(
      children: [
        SizedBox(
          height: 230,
          child: ListView.separated(
            controller: _scrollCtrl,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => ProductCard(product: products[i]),
          ),
        ),
        const SizedBox(height: 10),
        SmartDotsIndicator(
          count: products.length,
          currentPage: currentPage,
          maxVisible: 5,
        ),
      ],
    );
  }
}

// ── Popular section (con dots y zoom) ────────────────────────────────────────

class _PopularSection extends StatefulWidget {
  const _PopularSection();

  @override
  State<_PopularSection> createState() => _PopularSectionState();
}

class _PopularSectionState extends State<_PopularSection> {
  late final PageController _ctrl;
  double _page = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController(viewportFraction: 0.78);
    _ctrl.addListener(() {
      if (mounted) setState(() => _page = _ctrl.page ?? 0);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final popular = context.watch<ProductProvider>().popular;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
            title: AppStrings.popular, action: AppStrings.viewMore),
        const SizedBox(height: 16),
        SizedBox(
          height: 210,
          child: PageView.builder(
            controller: _ctrl,
            itemCount: popular.length,
            itemBuilder: (_, i) {
              final distance = (_page - i).abs().clamp(0.0, 1.0);
              final imageScale = 1.18 - (distance * 0.18);
              final cardScale = 1.0 - (distance * 0.04);
              return Transform.scale(
                scale: cardScale,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _ZoomablePopularCard(
                    product: popular[i],
                    imageScale: imageScale,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: SmartDotsIndicator(
            count: popular.length,
            currentPage: _page,
            maxVisible: 5,
          ),
        ),
      ],
    );
  }
}

// ── Popular card con imagen zoom ─────────────────────────────────────────────

class _ZoomablePopularCard extends StatelessWidget {
  final dynamic product;
  final double imageScale;

  const _ZoomablePopularCard(
      {required this.product, required this.imageScale});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.productDetail, extra: product),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
                color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Imagen con zoom
              Positioned.fill(
                child: AnimatedScale(
                  scale: imageScale,
                  duration: const Duration(milliseconds: 10),
                  curve: Curves.easeOut,
                  child: Image.network(
                    product.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.goldContainer,
                      child: const Icon(Icons.coffee_rounded,
                          color: AppColors.gold, size: 40),
                    ),
                  ),
                ),
              ),
              // Gradiente
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, AppColors.espresso.withOpacity(0.88)],
                      stops: const [0.4, 1.0],
                    ),
                  ),
                ),
              ),
              // Texto
              Positioned(
                bottom: 14,
                left: 14,
                right: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(PriceFormatter.format(product.price),
                            style: TextStyle(
                                color: AppColors.goldLight,
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                        const Icon(Icons.arrow_forward_rounded,
                            color: Colors.white54, size: 16),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Bottom Nav ───────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  const _BottomNav();

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 16,
              offset: Offset(0, -3))
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                  icon: Icons.home_rounded,
                  label: AppStrings.home,
                  selected: true,
                  onTap: () {}),
              _NavItem(
                  icon: Icons.receipt_long_outlined,
                  label: 'Pedidos',
                  onTap: () => context.push(AppRoutes.orderHistory)),
              // Bolsa con badge
              _NavItemBadge(
                icon: Icons.shopping_bag_outlined,
                label: AppStrings.bag,
                badge: cart.itemCount,
                onTap: () => context.push(AppRoutes.cart),
              ),
              // ❤️ Favoritos (reemplaza Chat)
              _NavItem(
                  icon: Icons.favorite_outline_rounded,
                  label: 'Favoritos',
                  onTap: () => context.push(AppRoutes.favorites)),
              _NavItem(
                  icon: Icons.person_outline_rounded,
                  label: AppStrings.profile,
                  onTap: () => context.push(AppRoutes.profile)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.gold : AppColors.textHint;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected)
              ShaderMask(
                shaderCallback: (b) =>
                    AppColors.goldGradient.createShader(b),
                child: Icon(icon, color: Colors.white, size: 22),
              )
            else
              Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: selected
                        ? FontWeight.w700
                        : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}

class _NavItemBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badge;
  final VoidCallback onTap;

  const _NavItemBadge({
    required this.icon,
    required this.label,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: AppColors.textHint, size: 22),
                if (badge > 0)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: const BoxDecoration(
                          gradient: AppColors.goldGradient,
                          shape: BoxShape.circle),
                      child: Center(
                        child: Text('$badge',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textHint)),
          ],
        ),
      ),
    );
  }
}
