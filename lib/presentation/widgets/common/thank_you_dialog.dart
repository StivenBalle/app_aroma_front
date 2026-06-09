import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';

class ThankYouDialog extends StatefulWidget {
  final int stars;
  const ThankYouDialog({super.key, required this.stars});

  static Future<void> show(BuildContext context, int stars) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ThankYouDialog(stars: stars),
    );
  }

  @override
  State<ThankYouDialog> createState() => _ThankYouDialogState();
}

class _ThankYouDialogState extends State<ThankYouDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _scale = Tween<double>(begin: 0.6, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
    // Auto-cerrar después de 2.5 segundos
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        child: Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Ícono animado
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    gradient: AppColors.goldGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.favorite_rounded,
                      color: Colors.white, size: 44),
                ),
                const SizedBox(height: 20),
                Text(
                  '¡Gracias por tu opinión!',
                  style: GoogleFonts.bebasNeue(
                    fontSize: 24,
                    color: AppColors.textPrimary,
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                // Estrellas seleccionadas
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < widget.stars
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: i < widget.stars
                          ? AppColors.gold
                          : AppColors.divider,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _message(widget.stars),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                // Barra de progreso de cierre automático
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1.0, end: 0.0),
                  duration: const Duration(milliseconds: 2500),
                  builder: (_, v, __) => LinearProgressIndicator(
                    value: v,
                    backgroundColor: AppColors.divider,
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.gold),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _message(int s) {
    switch (s) {
      case 1:
        return 'Lamentamos que no haya sido de tu agrado.\nTrabajamos para mejorar cada día.';
      case 2:
        return 'Gracias por tu honestidad.\nTu retroalimentación nos ayuda a mejorar.';
      case 3:
        return 'Nos alegra que te haya gustado.\nSeguiremos trabajando para sorprenderte.';
      case 4:
        return '¡Qué bueno que lo disfrutaste!\nEsperamos verte pronto de nuevo.';
      case 5:
        return '¡Nos hace muy felices tu calificación!\nEl sabor de la serranía llegó a tu corazón. ☕';
      default:
        return 'Tu opinión es muy valiosa para nosotros.';
    }
  }
}
