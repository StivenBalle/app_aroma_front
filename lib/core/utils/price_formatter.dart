/// Formatea precios en pesos colombianos (COP).
/// Ejemplo: 5000 → "COP $5.000"  |  150000 → "COP $150.000"
class PriceFormatter {
  static String format(double price) {
    return 'COP \$${_group(price.toInt())}';
  }

  /// Solo el número formateado, sin prefijo COP
  static String number(double price) => _group(price.toInt());

  static String _group(int value) {
    final str = value.toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) buf.write('.');
      buf.write(str[i]);
      count++;
    }
    return buf.toString().split('').reversed.join();
  }
}
