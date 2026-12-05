/// Muestra una calificación con hasta dos decimales y sin ceros sobrantes
/// (85.00 → 85, 8.50 → 8.5, 8.55 → 8.55).
String formatGrade(double valor) {
  final texto = valor.toStringAsFixed(2);
  return texto.replaceFirst(RegExp(r'\.?0+$'), '');
}
