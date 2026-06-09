import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/google_auth_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/app_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signInWithGoogle() async {
    final googleAuth = context.read<GoogleAuthProvider>();
    final user = await googleAuth.signIn();
    if (!mounted) return;
    if (user != null) {
      final auth = context.read<AuthProvider>();
      await auth.loginWithUser(user);
      if (!mounted) return;
      final isAdmin = auth.user?.isAdmin == true;
      context.go(isAdmin ? AppRoutes.adminDashboard : AppRoutes.home);
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_emailCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;
    if (ok) {
      // Redirigir según rol
      final isAdmin = auth.user?.isAdmin == true;
      context.go(isAdmin ? AppRoutes.adminDashboard : AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _LoginHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bienvenido',
                        style: GoogleFonts.bebasNeue(
                            fontSize: 32,
                            color: AppColors.textPrimary,
                            letterSpacing: 1.5)),
                    const SizedBox(height: 2),
                    Text('Inicia sesión para continuar',
                        style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: AppColors.textSecondary)),
                    const SizedBox(height: 28),
                    AppTextField(
                      hint: 'correo@ejemplo.com',
                      label: 'Correo electrónico',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon:
                          const Icon(Icons.email_outlined, size: 20),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Ingresa tu correo';
                        if (!v.contains('@')) return 'Correo inválido';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      hint: '••••••••',
                      label: AppStrings.password,
                      controller: _passCtrl,
                      obscure: true,
                      prefixIcon:
                          const Icon(Icons.lock_outline, size: 20),
                      validator: (v) => v == null || v.isEmpty
                          ? 'Ingresa tu contraseña'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push(AppRoutes.forgotPassword),
                        child: Text(AppStrings.forgotPassword,
                            style: GoogleFonts.poppins(
                                color: AppColors.gold, fontSize: 13)),
                      ),
                    ),
                    if (auth.error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.error, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(auth.error!,
                                  style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 13)),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    PrimaryButton(
                      label: AppStrings.login,
                      loading: auth.loading,
                      onPressed: _login,
                    ),
                    const SizedBox(height: 20),
                    _GoogleDivider(),
                    const SizedBox(height: 16),
                    _GoogleSignInButton(onTap: _signInWithGoogle),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(AppStrings.noAccount,
                            style: GoogleFonts.poppins(
                                color: AppColors.textSecondary,
                                fontSize: 13)),
                        GestureDetector(
                          onTap: () =>
                              context.push(AppRoutes.register),
                          child: Text(AppStrings.signUp,
                              style: GoogleFonts.poppins(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Hint de credenciales de prueba
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.goldContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.gold.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ShaderMask(
                                shaderCallback: (b) =>
                                    AppColors.goldGradient
                                        .createShader(b),
                                child: const Icon(Icons.info_outline,
                                    size: 16, color: Colors.white),
                              ),
                              const SizedBox(width: 6),
                              Text('Credenciales de prueba',
                                  style: GoogleFonts.poppins(
                                      color: AppColors.goldDark,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _cred('Usuario', 'usuario@aromaserranía.com'),
                          _cred('Clave', '123456'),
                          const SizedBox(height: 4),
                          _cred('Admin', 'admin@aromaserranía.com'),
                          _cred('Clave', 'admin123'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            // ── Versión del aplicativo ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Text(
                'Aroma de la Serranía · v1.0.0',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textHint,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cred(String role, String cred) {
    return Row(
      children: [
        Text('$role: ',
            style: GoogleFonts.poppins(
                color: AppColors.goldDark,
                fontWeight: FontWeight.w600,
                fontSize: 12)),
        Text(cred,
            style: GoogleFonts.sourceCodePro(
                color: AppColors.espresso,
                fontSize: 12)),
      ],
    );
  }
}

class _GoogleDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0xFFDDD8D0))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'O continúa con',
            style: GoogleFonts.poppins(
                fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
        const Expanded(child: Divider(color: Color(0xFFDDD8D0))),
      ],
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  final VoidCallback onTap;
  const _GoogleSignInButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final google = context.watch<GoogleAuthProvider>();

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: google.loading ? null : onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFDDD8D0), width: 1.5),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
        child: google.loading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.gold))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo G de Google hecho con colores oficiales
                  _GoogleLogo(),
                  const SizedBox(width: 12),
                  Text(
                    'Iniciar sesión con Google',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;

    // Arco rojo (top-right)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -1.1,
      1.85,
      false,
      Paint()
        ..color = const Color(0xFFEA4335)
        ..strokeWidth = size.width * 0.18
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt,
    );
    // Arco verde (bottom)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      0.75,
      1.35,
      false,
      Paint()
        ..color = const Color(0xFF34A853)
        ..strokeWidth = size.width * 0.18
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt,
    );
    // Arco azul (left)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      2.1,
      1.2,
      false,
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = size.width * 0.18
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt,
    );
    // Línea horizontal derecha (parte del "G")
    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx + r, cy),
      Paint()
        ..color = const Color(0xFFFBBC05)
        ..strokeWidth = size.width * 0.18
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LoginHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 40),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D0B09), AppColors.espresso],
        ),
        borderRadius:
            BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        children: [
          AppLogo(
            size: 130,
            borderWidth: 2,
            borderColor: AppColors.gold.withOpacity(0.5),
            padding: 8,
          ),
          const SizedBox(height: 16),
          ShaderMask(
            shaderCallback: (b) =>
                AppColors.goldGradient.createShader(b),
            child: Text(
              AppStrings.appName,
              style: GoogleFonts.bebasNeue(
                color: Colors.white,
                fontSize: 26,
                letterSpacing: 2,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          Text(AppStrings.appTagline,
              style: TextStyle(
                  color: AppColors.goldLight.withOpacity(0.7),
                  fontSize: 12,
                  letterSpacing: 1.5)),
        ],
      ),
    );
  }
}
