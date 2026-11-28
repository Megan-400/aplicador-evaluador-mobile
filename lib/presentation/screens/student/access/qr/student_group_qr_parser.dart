import '../student_access_code.dart';
import 'student_group_qr_payload.dart';

/// Convierte el contenido de un QR en un folio de grupo.
/// Formatos admitidos:
/// - Folio directo: `GRUPO1`.
/// - URL con parámetro `folio`:
///   `https://.../alumno/ingreso?folio=GRUPO1`.
abstract final class StudentGroupQrParser {
  static StudentGroupQrPayload parse(String rawValue) {
    final trimmedValue = rawValue.trim();

    if (trimmedValue.isEmpty) {
      throw const FormatException('El código QR está vacío.');
    }

    final extractedFolio = _extractFolio(trimmedValue);

    final normalizedFolio = StudentAccessCode.normalize(extractedFolio);

    final validationError = StudentAccessCode.validateFolio(normalizedFolio);

    if (validationError != null) {
      throw const FormatException('El código QR no contiene un folio válido.');
    }

    return StudentGroupQrPayload(groupFolio: normalizedFolio);
  }

  static String _extractFolio(String value) {
    final uri = Uri.tryParse(value);

    if (uri == null || !uri.hasScheme) {
      return value;
    }

    if (uri.scheme != 'https' && uri.scheme != 'http') {
      throw const FormatException(
        'El código QR utiliza un formato no compatible.',
      );
    }

    final folio = uri.queryParameters['folio']?.trim();

    if (folio == null || folio.isEmpty) {
      throw const FormatException(
        'El código QR no contiene el folio del grupo.',
      );
    }

    return folio;
  }
}
