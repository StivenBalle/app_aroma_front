import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.termsTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header('Última actualización: 1 de junio de 2025'),
            const SizedBox(height: 20),
            ..._sections.map((s) => _Section(title: s.$1, body: s.$2)),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Al usar la app, aceptas estos términos.',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _header(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textHint,
        fontSize: 13,
        fontStyle: FontStyle.italic,
      ),
    );
  }

  static final _sections = [
    (
      '1. Aceptación de los Términos',
      'Al acceder y utilizar la aplicación Aroma de la Serranía, usted acepta estar vinculado por estos Términos y Condiciones. Si no está de acuerdo con alguna parte de estos términos, no debe utilizar nuestra aplicación.'
    ),
    (
      '2. Uso del Servicio',
      'La aplicación está destinada únicamente para uso personal y no comercial. Usted se compromete a no utilizar el servicio para propósitos ilegales o no autorizados. Nos reservamos el derecho de suspender cuentas que violen estas condiciones.'
    ),
    (
      '3. Pedidos y Pagos',
      'Al realizar un pedido a través de la app, usted confirma que la información proporcionada es exacta. Los precios están expresados en pesos Colombianos (COP) e incluyen impuestos aplicables. Nos reservamos el derecho de cancelar pedidos con información incorrecta.'
    ),
    (
      '4. Política de Devoluciones',
      'Si el producto recibido no cumple con la calidad esperada, puede solicitar un reembolso o reposición dentro de las 24 horas siguientes a la entrega. Contacte a nuestro servicio al cliente a través de la app.'
    ),
    (
      '5. Privacidad de Datos',
      'Recopilamos información personal necesaria para procesar sus pedidos. Sus datos no serán vendidos a terceros. Para más detalles, consulte nuestra Política de Privacidad completa en el sitio web oficial.'
    ),
    (
      '6. Propiedad Intelectual',
      'Todo el contenido de esta aplicación, incluyendo logotipos, imágenes y textos, es propiedad de Aroma de la Serranía. Queda prohibida su reproducción sin autorización expresa.'
    ),
    (
      '7. Modificaciones',
      'Nos reservamos el derecho de modificar estos términos en cualquier momento. Las modificaciones entrarán en vigor inmediatamente después de su publicación en la aplicación. El uso continuado constituye la aceptación de los nuevos términos.'
    ),
    (
      '8. Contacto',
      'Para consultas sobre estos términos, contáctenos en: legal@aromaserrania.com o llámenos al +57 3188518424.'
    ),
  ];
}

class _Section extends StatelessWidget {
  final String title;
  final String body;
  const _Section({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
