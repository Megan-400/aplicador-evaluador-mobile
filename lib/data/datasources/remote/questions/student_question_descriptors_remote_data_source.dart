import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../domain/entities/questions/student_exam_question_descriptors.dart';
import '../../../models/questions/student_exam_question_descriptors_model.dart';

/// Consulta los metadatos protegidos de las preguntas mediante API v2.
/// Este endpoint no debe revelar el enunciado, las opciones ni los pares
/// de preguntas que todavía no han sido abiertas.
class StudentQuestionDescriptorsRemoteDataSource {
  StudentQuestionDescriptorsRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<StudentExamQuestionDescriptors> load({
    required String sessionToken,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(
              '${ApiConfig.baseUrlV2}'
              '/student/attempts/questions',
            ),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'token_sesion': sessionToken}),
          )
          .timeout(ApiConfig.timeout);

      final body = _decodeBody(response.body);

      if (response.statusCode == 200) {
        return StudentExamQuestionDescriptorsModel.fromJson(body);
      }

      throw _exceptionFor(response.statusCode, body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'El servicio tardó demasiado en '
            'consultar las preguntas.',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'No fue posible consultar las preguntas. '
            'Revisa tu conexión.',
      );
    } on FormatException catch (error) {
      throw ApiException(
        type: ApiFailureType.invalidResponse,
        message: error.message.isEmpty
            ? 'La respuesta de preguntas no tiene '
                  'un formato válido.'
            : error.message,
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message: 'No fue posible comunicarse con el servicio.',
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
      (403, 'EXAM_UNAVAILABLE') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message: serverMessage ?? 'El intento ya no está disponible.',
      ),

      (404, 'EXAM_UNAVAILABLE') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message: serverMessage ?? 'No se encontró un intento disponible.',
      ),

      (409, 'ATTEMPT_CLOSED') => ApiException(
        type: ApiFailureType.examUnavailable,
        statusCode: statusCode,
        message: serverMessage ?? 'El examen ya fue entregado.',
      ),

      (409, 'UPGRADE_REQUIRED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'Este intento requiere el '
                'contrato temporizado.',
      ),

      (422, 'REQUEST_FAILED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message:
            serverMessage ??
            'No fue posible consultar '
                'las preguntas.',
      ),

      (422, _) => ApiException(
        type: ApiFailureType.validation,
        statusCode: statusCode,
        message: serverMessage ?? 'La sesión del intento no es válida.',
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
            'El contrato de preguntas '
                'temporizadas todavía no '
                'está habilitado.',
      ),

      _ => ApiException(
        type: ApiFailureType.serviceUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'El servicio de preguntas '
                'no está disponible.',
      ),
    };
  }

  void close() {
    _client.close();
  }
}
