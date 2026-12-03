import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../domain/entities/answers/student_saved_answer.dart';
import '../../../models/answers/student_saved_answer_model.dart';

/// Registra una respuesta perteneciente a un intento activo.
///
/// De forma predeterminada utiliza el contrato v1.
///
/// Cuando [useTimedContract] es verdadero, utiliza el contrato v2,
/// que valida que la pregunta haya sido abierta y que su plazo
/// todavía se encuentre vigente.
class StudentAnswerRemoteDataSource {
  StudentAnswerRemoteDataSource({
    http.Client? client,
    this.useTimedContract = false,
  }) : _client = client ?? http.Client();

  final http.Client _client;

  /// Indica si las respuestas deben guardarse mediante API v2.
  final bool useTimedContract;

  Future<StudentSavedAnswer> save({
    required String sessionToken,
    required int questionId,
    required String answer,
  }) async {
    try {
      final baseUrl = useTimedContract
          ? ApiConfig.baseUrlV2
          : ApiConfig.baseUrl;

      final response = await _client
          .post(
            Uri.parse('$baseUrl/student/attempts/answers'),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'token_sesion': sessionToken,
              'examen_pregunta_id': questionId,
              'respuesta_texto': answer,
            }),
          )
          .timeout(ApiConfig.timeout);

      final body = _decodeBody(response.body);

      if (response.statusCode == 200) {
        return StudentSavedAnswerModel.fromJson(body, questionId: questionId);
      }

      throw _exceptionFor(response.statusCode, body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'El servicio tardó demasiado en '
            'guardar la respuesta.',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'No fue posible guardar la respuesta. '
            'Revisa tu conexión.',
      );
    } on FormatException catch (error) {
      throw ApiException(
        type: ApiFailureType.invalidResponse,
        message: error.message.isEmpty
            ? 'La confirmación de guardado no '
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
      // La pregunta aún no fue abierta mediante open-question.
      (409, 'QUESTION_NOT_OPEN') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'Abre la pregunta antes de '
                'responder.',
      ),

      // El plazo autoritativo de la pregunta ya terminó.
      (409, 'QUESTION_EXPIRED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'El tiempo de la pregunta '
                'terminó.',
      ),

      // El intento completo ya fue cerrado.
      (409, 'ATTEMPT_CLOSED') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message: serverMessage ?? 'El intento ya fue cerrado.',
      ),

      // El cliente intentó utilizar v1 en un intento temporizado.
      (409, 'UPGRADE_REQUIRED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'Este intento requiere el '
                'contrato temporizado.',
      ),

      (403, 'EXAM_UNAVAILABLE') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'La sesión del examen ya no '
                'está disponible.',
      ),

      (422, 'REQUEST_FAILED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'No fue posible guardar la '
                'respuesta.',
      ),

      (422, _) => ApiException(
        type: ApiFailureType.validation,
        statusCode: statusCode,
        message:
            serverMessage ??
            'La respuesta no tiene un '
                'formato válido.',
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
            'El guardado temporizado todavía '
                'no está habilitado.',
      ),

      _ => ApiException(
        type: ApiFailureType.serviceUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'El servicio de respuestas no '
                'está disponible.',
      ),
    };
  }

  void close() {
    _client.close();
  }
}
