import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../data/repositories/onboarding_repository.dart';
import '../../widgets/common/app_logo.dart';
import '../../widgets/common/smart_dots_indicator.dart';

class _OnboardingData {
  /// Ruta del asset local — reemplaza la imagen aquí:
  ///   assets/images/onboarding_1.png
  ///   assets/images/onboarding_2.png
  ///   assets/images/onboarding_3.png
  final String imageAsset;

  final String title;
  final String description;
  final Color accentColor;
  final IconData fallbackIcon;

  const _OnboardingData({
    required this.imageAsset,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.fallbackIcon,
  });
}

final _pages = <_OnboardingData>[
  _OnboardingData(
    // ── REEMPLAZA AQUÍ: assets/images/onboarding_1.png ──────────────────────
    imageAsset:
        'assets/images/WhatsApp Image 2026-06-01 at 5.46.53 PM (6).jpeg',
    title: 'Bienvenido a\nAroma de la Serranía',
    description:
        'El sabor auténtico de Aguachica, Cesar.\nGranos seleccionados a mano para cada taza.',
    accentColor: AppColors.gold,
    fallbackIcon: Icons.coffee_rounded,
  ),
  _OnboardingData(
    // ── REEMPLAZA AQUÍ: assets/images/onboarding_2.png ──────────────────────
    imageAsset:
        'assets/images/WhatsApp Image 2026-06-01 at 5.46.53 PM (5).jpeg',
    title: 'Elige tu café\nfavorito',
    description:
        'Cappuccino, latte, cold brew y más.\nPrepara tu pedido en segundos desde la app.',
    accentColor: AppColors.mountainBlue,
    fallbackIcon: Icons.local_cafe_rounded,
  ),
  _OnboardingData(
    // ── REEMPLAZA AQUÍ: assets/images/onboarding_3.png ──────────────────────
    imageAsset:
        'assets/images/WhatsApp Image 2026-06-01 at 5.46.53 PM (1).jpeg',
    title: 'Disfruta cada\nmomento',
    description:
        'Recibe tu pedido donde estés o pásalo\na recoger. Tu café listo cuando lo necesitas.',
    accentColor: AppColors.success,
    fallbackIcon: Icons.emoji_emotions_rounded,
  ),
];

// ── Pantalla principal ────────────────────────────────────────────────────────
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late final PageController _pageCtrl;
  late final AnimationController _contentCtrl;
  late final Animation<double> _contentFade;
  late final Animation<Offset> _contentSlide;
  double _page = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _pageCtrl = PageController();
    _pageCtrl.addListener(() {
      if (mounted) setState(() => _page = _pageCtrl.page ?? 0);
    });

    _contentCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _contentFade = CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOut);
    _contentSlide = Tween<Offset>(
            begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOut));
    _contentCtrl.forward();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    _contentCtrl.reset();
    _contentCtrl.forward();
  }

  Future<void> _finish() async {
    await OnboardingRepository().markCompleted();
    if (mounted) context.go(AppRoutes.login);
  }

  void _next() {
    final current = _pageCtrl.page?.round() ?? 0;
    if (current < _pages.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final int currentIdx = _page.round().clamp(0, _pages.length - 1);
    final current = _pages[currentIdx];
    final isLast = currentIdx == _pages.length - 1;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Carrusel de imágenes (fondo completo) ───────────────────
          PageView.builder(
            controller: _pageCtrl,
            itemCount: _pages.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (_, i) => _SlideBackground(
              data: _pages[i],
              pageValue: _page,
              index: i,
            ),
          ),

          // ── Contenido inferior ──────────────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomContent(
              data: current,
              page: _page,
              totalPages: _pages.length,
              contentFade: _contentFade,
              contentSlide: _contentSlide,
              isLast: isLast,
              onNext: _next,
              onSkip: _finish,
            ),
          ),

          // ── Logo + Skip arriba ───────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 20,
            right: 20,
            child: Row(
              children: [
                AppLogo(
                    size: 40,
                    borderWidth: 1.5,
                    borderColor: Colors.white54,
                    padding: 2),
                const SizedBox(width: 10),
                Text(
                  'Aroma de la Serranía',
                  style: GoogleFonts.bebasNeue(
                      color: Colors.white, fontSize: 16, letterSpacing: 1.5),
                ),
                const Spacer(),
                if (!isLast)
                  GestureDetector(
                    onTap: _finish,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.3)),
                      ),
                      child: Text('Omitir',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Slide de fondo con imagen y animación de zoom/parallax ───────────────────
class _SlideBackground extends StatelessWidget {
  final _OnboardingData data;
  final double pageValue;
  final int index;

  const _SlideBackground(
      {required this.data, required this.pageValue, required this.index});

  double get _distance => (pageValue - index).abs().clamp(0.0, 1.0);
  double get _imageScale => 1.12 - (_distance * 0.12); // 1.12 → 1.0

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Imagen
        AnimatedScale(
          scale: _imageScale,
          duration: const Duration(milliseconds: 10),
          child: Image.asset(
            data.imageAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _FallbackBackground(data: data),
          ),
        ),

        // Gradiente inferior para legibilidad
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.transparent,
                Color(0xE6000000)
              ],
              stops: [0.0, 0.35, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Fondo de placeholder cuando no hay imagen ─────────────────────────────────
class _FallbackBackground extends StatelessWidget {
  final _OnboardingData data;
  const _FallbackBackground({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.espresso,
            data.accentColor.withOpacity(0.6),
            AppColors.espresso,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: Center(
        child: Icon(
          data.fallbackIcon,
          size: 160,
          color: Colors.white.withOpacity(0.08),
        ),
      ),
    );
  }
}

// ── Panel inferior: texto + dots + botón ─────────────────────────────────────
class _BottomContent extends StatelessWidget {
  final _OnboardingData data;
  final double page;
  final int totalPages;
  final Animation<double> contentFade;
  final Animation<Offset> contentSlide;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const _BottomContent({
    required this.data,
    required this.page,
    required this.totalPages,
    required this.contentFade,
    required this.contentSlide,
    required this.isLast,
    required this.onNext,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          28, 32, 28, MediaQuery.of(context).padding.bottom + 28),
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Texto animado ─────────────────────────────────────────
          FadeTransition(
            opacity: contentFade,
            child: SlideTransition(
              position: contentSlide,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Acento de color
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: data.accentColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    data.title,
                    style: GoogleFonts.bebasNeue(
                      color: Colors.white,
                      fontSize: 34,
                      letterSpacing: 1.2,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    data.description,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.78),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── Dots debajo de la descripción ────────────────────────
          SmartDotsIndicator(
            count: totalPages,
            currentPage: page,
            maxVisible: 5,
            activeColor: data.accentColor,
            inactiveColor: Colors.white38,
            dotSize: 8,
          ),

          const SizedBox(height: 28),

          // ── Botón siguiente / empezar ─────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _NextButton(
                isLast: isLast,
                accentColor: data.accentColor,
                onTap: onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Botón siguiente / empezar ─────────────────────────────────────────────────
class _NextButton extends StatelessWidget {
  final bool isLast;
  final Color accentColor;
  final VoidCallback onTap;

  const _NextButton({
    required this.isLast,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isLast ? 28 : 20,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: accentColor,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLast)
              Text('¡Comenzar!',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14))
            else
              const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }
}
