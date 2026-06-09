import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/routes/app_router.dart';
import '../../widgets/common/app_logo.dart';
import '../../widgets/common/custom_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  // ── Controladores ────────────────────────────────────────────────────────
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();

  // ── Los 6 campos individuales del código OTP ─────────────────────────────
  final List<TextEditingController> _otpCtrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocuses = List.generate(6, (_) => FocusNode());

  // ── Estado ────────────────────────────────────────────────────────────────
  bool    _loading  = false;
  bool    _codeSent = false;
  bool    _passVisible       = false;
  bool    _confirmVisible    = false;
  String? _error;
  String? _devCode;     // código retornado por el backend (sólo en dev)

  // ── Temporizador de expiración (15 min) ──────────────────────────────────
  Timer?  _countdownTimer;
  int     _secondsLeft = 0;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    for (final c in _otpCtrls) c.dispose();
    for (final f in _otpFocuses) f.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  // ── Lógica ────────────────────────────────────────────────────────────────
  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Ingresa un correo electrónico válido');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final resp = await Dio().post(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.forgotPassword}',
        data: {'email': email},
      );
      final data = resp.data['data'] ?? resp.data;
      _startCountdown();
      setState(() {
        _codeSent = true;
        _devCode  = data['code'] as String?;
      });
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? 'No se pudo enviar el código';
      setState(() => _error = msg is List ? msg.first : msg.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final code = _otpCtrls.map((c) => c.text).join();
    if (code.length != 6) {
      setState(() => _error = 'Ingresa el código completo de 6 dígitos');
      return;
    }
    if (_passCtrl.text.length < 6) {
      setState(() => _error = 'La contraseña debe tener al menos 6 caracteres');
      return;
    }
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Las contraseñas no coinciden');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await Dio().post(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.resetPassword}',
        data: {'token': code, 'newPassword': _passCtrl.text},
      );
      _countdownTimer?.cancel();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text('Contraseña actualizada. Inicia sesión.'),
          ]),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      context.go(AppRoutes.login);
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? 'Código inválido o expirado';
      setState(() => _error = msg is List ? msg.first : msg.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _secondsLeft = 15 * 60;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft <= 0) {
        _countdownTimer?.cancel();
        if (mounted) setState(() {});
        return;
      }
      if (mounted) setState(() => _secondsLeft--);
    });
  }

  void _resendCode() {
    for (final c in _otpCtrls) c.clear();
    setState(() {
      _codeSent = false;
      _devCode  = null;
      _error    = null;
    });
    _countdownTimer?.cancel();
    _otpFocuses.first.requestFocus();
  }

  String get _countdownText {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // ── UI ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStepIndicator(),
                  const SizedBox(height: 28),
                  _buildTitle(),
                  const SizedBox(height: 24),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _codeSent
                        ? _buildStep2()
                        : _buildStep1(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    _buildErrorBox(),
                  ],
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: _codeSent ? 'Cambiar contraseña' : 'Enviar código',
                    loading: _loading,
                    onPressed: _codeSent ? _resetPassword : _sendCode,
                  ),
                  const SizedBox(height: 12),
                  if (_codeSent)
                    Center(
                      child: TextButton.icon(
                        onPressed: _secondsLeft > 0 ? null : _resendCode,
                        icon: Icon(Icons.refresh_rounded,
                            size: 16,
                            color: _secondsLeft > 0
                                ? AppColors.textHint
                                : AppColors.gold),
                        label: Text(
                          _secondsLeft > 0
                              ? 'Reenviar en $_countdownText'
                              : 'Reenviar código',
                          style: TextStyle(
                              color: _secondsLeft > 0
                                  ? AppColors.textHint
                                  : AppColors.gold,
                              fontSize: 13),
                        ),
                      ),
                    ),
                  Center(
                    child: TextButton(
                      onPressed: () => context.go(AppRoutes.login),
                      child: const Text('Volver al inicio de sesión',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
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

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D0B09), AppColors.espresso],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        children: [
          AppLogo(size: 80, borderWidth: 2,
              borderColor: AppColors.gold.withOpacity(0.5), padding: 6),
          const SizedBox(height: 12),
          ShaderMask(
            shaderCallback: (b) => AppColors.goldGradient.createShader(b),
            child: const Icon(Icons.lock_reset_rounded,
                color: Colors.white, size: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      children: [
        _StepDot(number: 1, active: true, done: _codeSent),
        _StepLine(done: _codeSent),
        _StepDot(number: 2, active: _codeSent, done: false),
      ],
    );
  }

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _codeSent ? 'Nueva contraseña' : 'Recuperar acceso',
          style: GoogleFonts.bebasNeue(
              fontSize: 30,
              color: AppColors.textPrimary,
              letterSpacing: 1.5),
        ),
        const SizedBox(height: 4),
        Text(
          _codeSent
              ? 'Ingresa el código que recibiste y tu nueva contraseña'
              : 'Te enviaremos un código de verificación de 6 dígitos',
          style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5),
        ),
      ],
    );
  }

  Widget _buildStep1() {
    return Column(
      key: const ValueKey('step1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Correo electrónico',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'correo@ejemplo.com',
            prefixIcon: const Icon(Icons.email_outlined,
                size: 20, color: AppColors.textHint),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      key: const ValueKey('step2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Dev code banner (solo en desarrollo)
        if (_devCode != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.goldContainer,
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: AppColors.gold.withOpacity(0.4)),
            ),
            child: Row(
              children: [
                ShaderMask(
                  shaderCallback: (b) =>
                      AppColors.goldGradient.createShader(b),
                  child: const Icon(Icons.code_rounded,
                      size: 18, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Código de verificación',
                          style: TextStyle(
                              color: AppColors.espresso,
                              fontWeight: FontWeight.w700,
                              fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(
                        _devCode!,
                        style: GoogleFonts.sourceCodePro(
                            color: AppColors.espresso,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6),
                      ),
                    ],
                  ),
                ),
                if (_secondsLeft > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_countdownText,
                        style: const TextStyle(
                            color: AppColors.goldDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Cajas OTP
        const Text('Código de 6 dígitos',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (i) => _OtpBox(
            controller: _otpCtrls[i],
            focusNode: _otpFocuses[i],
            onChanged: (val) {
              if (val.isNotEmpty && i < 5) {
                _otpFocuses[i + 1].requestFocus();
              }
              setState(() {});
            },
            onBackspace: () {
              if (_otpCtrls[i].text.isEmpty && i > 0) {
                _otpFocuses[i - 1].requestFocus();
                _otpCtrls[i - 1].clear();
              }
            },
          )),
        ),
        const SizedBox(height: 20),

        // Nueva contraseña
        const Text('Nueva contraseña',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: _passCtrl,
          obscureText: !_passVisible,
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline,
                size: 20, color: AppColors.textHint),
            suffixIcon: IconButton(
              icon: Icon(
                _passVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20, color: AppColors.textHint,
              ),
              onPressed: () =>
                  setState(() => _passVisible = !_passVisible),
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Confirmar contraseña
        const Text('Confirmar contraseña',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmCtrl,
          obscureText: !_confirmVisible,
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline,
                size: 20, color: AppColors.textHint),
            suffixIcon: IconButton(
              icon: Icon(
                _confirmVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20, color: AppColors.textHint,
              ),
              onPressed: () =>
                  setState(() => _confirmVisible = !_confirmVisible),
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBox() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_error!,
                style: const TextStyle(
                    color: AppColors.error, fontSize: 13, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

// ── Indicador de paso ─────────────────────────────────────────────────────────
class _StepDot extends StatelessWidget {
  final int number;
  final bool active;
  final bool done;
  const _StepDot(
      {required this.number, required this.active, required this.done});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 32, height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient:
            (active || done) ? AppColors.goldGradient : null,
        color: (active || done) ? null : AppColors.divider,
      ),
      child: Center(
        child: done
            ? const Icon(Icons.check_rounded,
                color: Colors.white, size: 16)
            : Text(
                '$number',
                style: TextStyle(
                  color: active ? Colors.white : AppColors.textHint,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool done;
  const _StepLine({required this.done});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: done ? AppColors.goldGradient : null,
          color: done ? null : AppColors.divider,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

// ── Caja individual del código OTP ─────────────────────────────────────────────
class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspace;
  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = controller.text.isNotEmpty;
    return SizedBox(
      width: 46, height: 54,
      child: KeyboardListener(
        focusNode: FocusNode(),
        onKeyEvent: (event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace) {
            onBackspace();
          }
        },
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          maxLength: 1,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: GoogleFonts.bebasNeue(
              fontSize: 24,
              color: AppColors.textPrimary,
              letterSpacing: 0),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor:
                hasValue ? AppColors.goldContainer : AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: hasValue
                  ? const BorderSide(color: AppColors.gold, width: 1.5)
                  : const BorderSide(color: AppColors.divider, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.gold, width: 2),
            ),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
