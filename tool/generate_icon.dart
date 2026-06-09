// Genera assets/images/logo_icon.png con fondo blanco y padding lateral.
// Uso: dart run tool/generate_icon.dart
//
// El logo ocupa el 70 % del área (15 % de padding en cada lado).

import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  const int canvasSize = 1024; // tamaño final del ícono
  const int padding = 154;     // ~15 % de padding en cada borde
  const int logoSize = canvasSize - padding * 2; // ~716 px

  final logoFile = File('assets/images/logo.png');
  if (!logoFile.existsSync()) {
    print('ERROR: assets/images/logo.png no encontrado.');
    exit(1);
  }

  print('Leyendo logo...');
  final original = img.decodePng(logoFile.readAsBytesSync())!;

  // Canvas blanco
  final canvas = img.Image(width: canvasSize, height: canvasSize);
  img.fill(canvas, color: img.ColorRgba8(255, 255, 255, 255));

  // Redimensionar logo
  final resized = img.copyResize(
    original,
    width: logoSize,
    height: logoSize,
    interpolation: img.Interpolation.cubic,
  );

  // Pegar en el centro
  img.compositeImage(
    canvas,
    resized,
    dstX: padding,
    dstY: padding,
  );

  // Guardar
  final outFile = File('assets/images/logo_icon.png');
  outFile.writeAsBytesSync(img.encodePng(canvas));
  print('✓ Generado: ${outFile.path}  (${canvasSize}x${canvasSize}, padding: $padding px)');
}
