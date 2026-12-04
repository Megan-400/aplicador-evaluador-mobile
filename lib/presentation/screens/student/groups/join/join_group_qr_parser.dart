import 'join_group_code.dart';

/// Extrae y valida un código de grupo a partir del contenido de un QR.
///
/// Formatos admitidos:
/// - Código directo: `ABC123`.
/// - URL con parámetro `codigo` (o `code`/`folio` como compatibilidad):
///   `https://.../grupo?codigo=ABC123`.
abstract final class JoinGroupQrParser {
  static const List<String> _urlParams = <String>['codigo', 'code', 'folio'];

  static String parse(String rawValue) {
    final trimmed = rawValue.trim();

    if (trimmed.isEmpty) {
      throw const FormatException('El código QR está vacío.');
    }

    final extracted = _extractCode(trimmed);
    final normalized = JoinGroupCode.normalize(extracted);
    final validationError = JoinGroupCode.validate(normalized);

    if (validationError != null) {
      throw const FormatException(
        'El código QR no contiene un código de grupo válido.',
      );
    }

    return normalized;
  }

  static String _extractCode(String value) {
    final uri = Uri.tryParse(value);

    if (uri == null || !uri.hasScheme) {
      return value;
    }

    if (uri.scheme != 'https' && uri.scheme != 'http') {
      throw const FormatException(
        'El código QR utiliza un formato no compatible.',
      );
    }

    for (final param in _urlParams) {
      final code = uri.queryParameters[param]?.trim();
      if (code != null && code.isNotEmpty) {
        return code;
      }
    }

    throw const FormatException(
      'El código QR no contiene el código del grupo.',
    );
  }
}
