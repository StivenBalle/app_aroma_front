import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../../data/repositories/onboarding_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;
  late Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800));
    _fade = CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn));
    _scale = Tween<double>(begin: 0.75, end: 1.0).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve:
                const Interval(0.0, 0.6, curve: Curves.elasticOut)));
    _taglineFade = CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.5, 1.0, curve: Curves.easeIn));
    _ctrl.forward();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2800));
    if (!mounted) return;

    // 1. Verificar si es la primera vez
    final onboardingDone = await OnboardingRepository().isCompleted();
    if (!mounted) return;
    if (!onboardingDone) {
      context.go(AppRoutes.onboarding);
      return;
    }

    // 2. Verificar sesión activa
    final auth = context.read<AuthProvider>();
    await auth.checkAuth();
    if (!mounted) return;
    if (auth.status == AuthStatus.authenticated) {
      context.go(
          auth.user?.isAdmin == true ? AppRoutes.adminDashboard : AppRoutes.home);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.espresso,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D0B09), AppColors.espresso, Color(0xFF2C2018)],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: _CoffeeBeanPatternPainter())),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _fade,
                    child: ScaleTransition(
                      scale: _scale,
                      child: _LogoWidget(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _taglineFade,
                    child: Column(
                      children: [
                        ShaderMask(
                          shaderCallback: (b) =>
                              AppColors.goldGradient.createShader(b),
                          child: Text(
                            AppStrings.appTagline,
                            style: GoogleFonts.bebasNeue(
                              color: Colors.white,
                              fontSize: 18,
                              letterSpacing: 3.0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.appSince,
                          style: TextStyle(
                            color:
                                AppColors.goldLight.withOpacity(0.6),
                            fontSize: 12,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 64),
                  FadeTransition(
                    opacity: _taglineFade,
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: AppColors.gold.withOpacity(0.7),
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withOpacity(0.3),
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
      child: AppLogo(
        size: 200,
        borderWidth: 2.5,
        borderColor: AppColors.gold.withOpacity(0.6),
        padding: 10,
      ),
    );
  }
}

class _FallbackLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          shape: BoxShape.circle, color: AppColors.espressoMedium),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (b) =>
                AppColors.goldGradient.createShader(b),
            child: const Icon(Icons.coffee_rounded,
                size: 64, color: Colors.white),
          ),
          const SizedBox(height: 4),
          ShaderMask(
            shaderCallback: (b) =>
                AppColors.goldGradient.createShader(b),
            child: Text('CAFÉ',
                style: GoogleFonts.bebasNeue(
                    color: Colors.white,
                    fontSize: 24,
                    letterSpacing: 8)),
          ),
        ],
      ),
    );
  }
}

class _CoffeeBeanPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.gold.withOpacity(0.04)
      ..style = PaintingStyle.fill;
    const positions = [
      Offset(0.1, 0.1), Offset(0.85, 0.08), Offset(0.5, 0.05),
      Offset(0.05, 0.5), Offset(0.9, 0.45), Offset(0.2, 0.85),
      Offset(0.75, 0.8), Offset(0.45, 0.92), Offset(0.6, 0.3),
      Offset(0.15, 0.65), Offset(0.8, 0.65),
    ];
    for (final pos in positions) {
      final c = Offset(size.width * pos.dx, size.height * pos.dy);
      canvas.drawOval(
          Rect.fromCenter(center: c, width: 20, height: 14), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
