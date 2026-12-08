DateTime? parseApiDate(Object? valor) {
  if (valor is! String) return null;
  return DateTime.tryParse(valor)?.toLocal();
}

/// Conserva los componentes del calendario incluso si el dispositivo cambia de zona.
DateTime? parseApiCalendarDate(Object? value) {
  if (value == null) return null;
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('La fecha debe tener formato YYYY-MM-DD.');
  }
  final parts = value.split('-');
  final date = DateTime.utc(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
  if (formatApiCalendarDate(date) != value) {
    throw const FormatException('La fecha no es válida.');
  }
  return date;
}

String formatApiCalendarDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String formatDate(DateTime fecha) {
  final dia = fecha.day.toString().padLeft(2, '0');
  final mes = fecha.month.toString().padLeft(2, '0');
  return '$dia/$mes/${fecha.year}';
}

String formatDateTime(DateTime fecha) {
  final hora = fecha.hour.toString().padLeft(2, '0');
  final minuto = fecha.minute.toString().padLeft(2, '0');
  return '${formatDate(fecha)} $hora:$minuto';
}
