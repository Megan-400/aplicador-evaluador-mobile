abstract final class JsonValueParser {
  static bool requiredBool(Object? value, {required String field}) {
    final parsed = nullableBool(value);

    if (parsed != null) {
      return parsed;
    }

    throw FormatException(
      'El campo $field no es booleano. '
      'Valor recibido: ${_safeValue(value)}; '
      'tipo: ${value.runtimeType}.',
    );
  }

  static bool? nullableBool(Object? value) {
    if (value == null) {
      return null;
    }

    if (value is bool) {
      return value;
    }

    if (value is num) {
      if (value == 1) {
        return true;
      }

      if (value == 0) {
        return false;
      }

      return null;
    }

    if (value is String) {
      final normalized = value.trim().toLowerCase();

      const trueValues = {
        'true',
        '1',
        't',
        'yes',
        'y',
        'si',
        'sí',
        'verdadero',
      };

      const falseValues = {'false', '0', 'f', 'no', 'n', 'falso'};

      if (trueValues.contains(normalized)) {
        return true;
      }

      if (falseValues.contains(normalized)) {
        return false;
      }
    }

    return null;
  }

  static String _safeValue(Object? value) {
    if (value == null) {
      return 'null';
    }

    final text = value.toString();

    if (text.length <= 40) {
      return '"$text"';
    }

    return '"${text.substring(0, 40)}..."';
  }
}
