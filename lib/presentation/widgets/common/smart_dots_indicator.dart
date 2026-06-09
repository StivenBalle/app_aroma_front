import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Indicador de puntos que muestra máximo [maxVisible] dots.
/// Si hay más items, los puntos de los extremos se achican y desvanecen
/// para dar la sensación de "hay más".
class SmartDotsIndicator extends StatelessWidget {
  final int count;
  final double currentPage;
  final int maxVisible;
  final Color activeColor;
  final Color inactiveColor;
  final double dotSize;
  final double spacing;

  const SmartDotsIndicator({
    super.key,
    required this.count,
    required this.currentPage,
    this.maxVisible = 5,
    this.activeColor = AppColors.gold,
    this.inactiveColor = AppColors.divider,
    this.dotSize = 7,
    this.spacing = 5,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 1) return const SizedBox.shrink();

    final int current = currentPage.round().clamp(0, count - 1);

    // Si caben todos, muéstralos sin lógica de ventana
    if (count <= maxVisible) {
      return _buildDots(List.generate(count, (i) => i), current);
    }

    // Ventana deslizante centrada en el dot activo
    int start = (current - maxVisible ~/ 2).clamp(0, count - maxVisible);
    final end = (start + maxVisible).clamp(0, count);
    start = (end - maxVisible).clamp(0, count - maxVisible);

    final visibleIndices = List.generate(maxVisible, (i) => start + i);
    return _buildDots(visibleIndices, current,
        showLeftOverflow: start > 0,
        showRightOverflow: end < count);
  }

  Widget _buildDots(
    List<int> indices,
    int current, {
    bool showLeftOverflow = false,
    bool showRightOverflow = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(indices.length, (pos) {
        final idx = indices[pos];
        final isActive = idx == current;

        // Factor de escala: los extremos del overflow se achican
        double scaleFactor = 1.0;
        if (showLeftOverflow && pos == 0) scaleFactor = 0.55;
        if (showLeftOverflow && pos == 1) scaleFactor = 0.78;
        if (showRightOverflow && pos == indices.length - 1) scaleFactor = 0.55;
        if (showRightOverflow && pos == indices.length - 2) scaleFactor = 0.78;

        final double size = dotSize * (isActive ? 1.0 : scaleFactor);
        final double opacity = isActive ? 1.0 : (0.4 + 0.6 * scaleFactor);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          margin: EdgeInsets.symmetric(horizontal: spacing / 2),
          width: isActive ? dotSize * 2.4 : size,
          height: size,
          decoration: BoxDecoration(
            color: (isActive ? activeColor : inactiveColor)
                .withOpacity(opacity),
            borderRadius: BorderRadius.circular(dotSize),
          ),
        );
      }),
    );
  }
}
