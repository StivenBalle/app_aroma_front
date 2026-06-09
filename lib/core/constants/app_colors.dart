import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Paleta principal extraída del logo
  static const Color gold = Color(0xFFC4943A);         // Dorado del logo
  static const Color goldLight = Color(0xFFD4A843);    // Dorado claro
  static const Color goldDark = Color(0xFF8B6220);     // Dorado oscuro
  static const Color goldContainer = Color(0xFFF5EDD8);// Fondo dorado suave

  static const Color espresso = Color(0xFF1A1614);     // Negro espresso del logo
  static const Color espressoMedium = Color(0xFF2C2520);
  static const Color espressoLight = Color(0xFF3D3530);

  static const Color mountainBlue = Color(0xFF8A9BAE); // Azul gris de las montañas
  static const Color mountainBrown = Color(0xFF7A5C2E);// Café montaña

  // Aliases para mantener compatibilidad con el código existente
  static const Color primary = gold;
  static const Color primaryDark = goldDark;
  static const Color primaryLight = goldLight;
  static const Color primaryContainer = goldContainer;

  static const Color secondary = espresso;
  static const Color secondaryLight = espressoMedium;

  static const Color background = Color(0xFFFAF7F2);   // Blanco cálido
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF2EDE6);
  static const Color surfaceDark = Color(0xFF242018);  // Superficie oscura

  static const Color textPrimary = Color(0xFF1A1614);
  static const Color textSecondary = Color(0xFF5C524A);
  static const Color textHint = Color(0xFFAA9E94);
  static const Color textOnDark = Color(0xFFFFFFFF);

  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFA726);

  static const Color divider = Color(0xFFEDE8E0);
  static const Color shadow = Color(0x18000000);

  static const Color star = Color(0xFFC4943A); // Estrellas en dorado del logo

  // Gradientes
  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [espresso, Color(0xFF2C2018)],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldLight, goldDark],
  );

  static const LinearGradient cardDarkGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [espressoMedium, espresso],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.transparent, Color(0xDD1A1614)],
    stops: [0.3, 1.0],
  );
}
