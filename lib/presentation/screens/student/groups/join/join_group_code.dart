/// Reglas para validar un código de grupo.
/// Sincronizadas con el contrato definitivo de la API
/// (`[A-Z0-9]+`, entre 1 y 16 caracteres).
abstract final class JoinGroupCode {
  static const int minimumLength = 1;
  static const int maximumLength = 16;

  static final RegExp _allowedPattern = RegExp(r'^[A-Z0-9]+$');

  /// Normaliza el valor capturado por el alumno.
  /// Elimina espacios para compatibilidad con la entrada manual
  /// existente y devuelve el código en mayúsculas.
  static String normalize(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();
  }

  /// Devuelve un mensaje cuando el código no cumple el formato esperado.
  static String? validate(String? value) {
    final normalized = normalize(value ?? '');

    if (normalized.isEmpty) {
      return 'Ingresa el código del grupo.';
    }

    if (normalized.length > maximumLength) {
      return 'El código puede contener hasta '
          '$maximumLength caracteres.';
    }

    if (!_allowedPattern.hasMatch(normalized)) {
      return 'El código solo puede contener letras y números.';
    }

    return null;
  }

  /// Indica si el código tiene el formato local válido.
  static bool isValid(String? value) {
    return validate(value) == null;
  }
}

/// Resultado devuelto al intentar unirse a un grupo.
enum JoinGroupResultStatus {
  success,
  invalidCode,
  alreadyMember,
  expiredCode,
  connectionError,
}

/// Resultado del intento de unión.
class JoinGroupResult {
  const JoinGroupResult({
    required this.status,
    required this.message,
    this.groupName,
  });

  final JoinGroupResultStatus status;
  final String message;
  final String? groupName;

  bool get isSuccess => status == JoinGroupResultStatus.success;
}
