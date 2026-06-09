import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';

/// Logo de la app siempre con fondo blanco y esquinas redondeadas.
/// Úsalo en splash, login, header, perfil, etc.
class AppLogo extends StatelessWidget {
  final double size;
  final bool circular;
  final double borderWidth;
  final Color borderColor;
  final Color backgroundColor;
  final double padding;

  const AppLogo({
    super.key,
    this.size = 80,
    this.circular = true,
    this.borderWidth = 0,
    this.borderColor = AppColors.gold,
    this.backgroundColor = Colors.white,
    this.padding = 6,
  });

  @override
  Widget build(BuildContext context) {
    final shape = circular ? BoxShape.circle : BoxShape.rectangle;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: shape,
        borderRadius: circular ? null : BorderRadius.circular(size * 0.22),
        border: borderWidth > 0
            ? Border.all(color: borderColor, width: borderWidth)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: size * 0.15,
            offset: Offset(0, size * 0.04),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: circular
            ? BorderRadius.circular(size / 2)
            : BorderRadius.circular(size * 0.22),
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _FallbackLogo(size: size),
          ),
        ),
      ),
    );
  }
}

class _FallbackLogo extends StatelessWidget {
  final double size;
  const _FallbackLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ShaderMask(
          shaderCallback: (b) => AppColors.goldGradient.createShader(b),
          child: Icon(Icons.coffee_rounded,
              size: size * 0.45, color: Colors.white),
        ),
        ShaderMask(
          shaderCallback: (b) => AppColors.goldGradient.createShader(b),
          child: Text(
            'CAFÉ',
            style: GoogleFonts.bebasNeue(
              color: Colors.white,
              fontSize: size * 0.18,
              letterSpacing: 4,
            ),
          ),
        ),
      ],
    );
  }
}
