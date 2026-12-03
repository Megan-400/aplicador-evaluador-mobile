import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../domain/entities/finish/student_finished_attempt.dart';
import '../../../models/finish/student_finished_attempt_model.dart';

/// Finaliza un intento mediante la API del alumno.
/// - De forma predeterminada utiliza el contrato v1.
/// - Cuando [useTimedContract] es verdadero, utiliza el contrato v2
///   correspondiente a los intentos con control autoritativo por pregunta.
class StudentFinishAttemptRemoteDataSource {
  StudentFinishAttemptRemoteDataSource({
    http.Client? client,
    this.useTimedContract = false,
  }) : _client = client ?? http.Client();

  final http.Client _client;

  /// Indica si la entrega debe realizarse mediante API v2.
  final bool useTimedContract;

  Future<StudentFinishedAttempt> finish({required String sessionToken}) async {
    try {
      final baseUrl = useTimedContract
          ? ApiConfig.baseUrlV2
          : ApiConfig.baseUrl;

      final response = await _client
          .post(
            Uri.parse('$baseUrl/student/attempts/finish'),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'token_sesion': sessionToken}),
          )
          .timeout(ApiConfig.timeout);

      final body = _decodeBody(response.body);

      if (response.statusCode == 200) {
        return StudentFinishedAttemptModel.fromJson(body);
      }

      throw _exceptionFor(response.statusCode, body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'El servicio tardó demasiado en '
            'confirmar la entrega.',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'No fue posible entregar el examen. '
            'Revisa tu conexión.',
      );
    } on FormatException catch (error) {
      throw ApiException(
        type: ApiFailureType.invalidResponse,
        message: error.message.isEmpty
            ? 'La confirmación de entrega no '
                  'tiene un formato válido.'
            : error.message,
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'No fue posible comunicarse con '
            'el servicio.',
      );
    }
  }

  Map<String, dynamic> _decodeBody(String body) {
    final decoded = jsonDecode(body);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('La respuesta no es un objeto JSON.');
    }

    return decoded;
  }

  ApiException _exceptionFor(int statusCode, Map<String, dynamic> body) {
    final code = body['code']?.toString();

    final serverMessage = body['message']?.toString();

    return switch ((statusCode, code)) {
      /// El intento ya fue cerrado.
      /// Aunque finish/v2 es idempotente, se conserva este mapeo para
      /// respuestas de conflicto procedentes de despliegues anteriores
      /// o de condiciones adicionales del backend.

      (409, 'ATTEMPT_CLOSED') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message: serverMessage ?? 'El intento ya fue cerrado.',
      ),

      /// El cliente intentó completar mediante un contrato incompatible
      /// con el intento temporizado.
      (409, 'UPGRADE_REQUIRED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'Este intento requiere el '
                'contrato temporizado.',
      ),

      /// El plazo global del intento terminó.
      /// El backend puede cerrar el intento automáticamente. Si devuelve
      /// el intento finalizado con HTTP 200, se procesa como éxito. Este
      /// caso cubre únicamente una respuesta explícita de conflicto.
      (409, 'TIME_EXPIRED') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'El tiempo global del examen '
                'terminó.',
      ),

      (403, 'EXAM_UNAVAILABLE') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'El intento ya no está '
                'disponible.',
      ),

      (404, 'EXAM_UNAVAILABLE') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'No se encontró un intento '
                'disponible.',
      ),

      (422, 'REQUEST_FAILED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'No fue posible entregar '
                'el examen.',
      ),

      (422, _) => ApiException(
        type: ApiFailureType.validation,
        statusCode: statusCode,
        message:
            serverMessage ??
            'La sesión del intento no '
                'es válida.',
      ),

      (429, _) => ApiException(
        type: ApiFailureType.rateLimited,
        statusCode: statusCode,
        message:
            serverMessage ??
            'Espera un momento antes de '
                'volver a intentarlo.',
      ),

      (503, 'MIGRATION_REQUIRED') => ApiException(
        type: ApiFailureType.migrationRequired,
        statusCode: statusCode,
        message:
            serverMessage ??
            'La entrega temporizada todavía '
                'no está habilitada.',
      ),

      _ => ApiException(
        type: ApiFailureType.serviceUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'El servicio de entrega no está '
                'disponible.',
      ),
    };
  }

  void close() {
    _client.close();
  }
}
