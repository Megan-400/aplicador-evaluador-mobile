import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../domain/entities/questions/student_question_time.dart';
import '../../../models/questions/student_question_time_model.dart';

class StudentQuestionTimeRemoteDataSource {
  StudentQuestionTimeRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<StudentQuestionTime> synchronize({
    required String sessionToken,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(
              '${ApiConfig.baseUrlV2}'
              '/student/attempts/time',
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
        return StudentQuestionTimeModel.fromJson(body);
      }

      throw _exceptionFor(response.statusCode, body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'El servicio tardó demasiado en '
            'sincronizar el tiempo.',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message:
            'No fue posible sincronizar el tiempo. '
            'Revisa tu conexión.',
      );
    } on FormatException catch (error) {
      throw ApiException(
        type: ApiFailureType.invalidResponse,
        message: error.message.isEmpty
            ? 'La respuesta de tiempo no tiene '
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
      (422, 'REQUEST_FAILED') => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message: serverMessage ?? 'No fue posible sincronizar el tiempo.',
      ),
      (422, _) => const ApiException(
        type: ApiFailureType.validation,
        statusCode: 422,
        message: 'La sesión del intento no es válida.',
      ),
      (429, _) => const ApiException(
        type: ApiFailureType.rateLimited,
        statusCode: 429,
        message:
            'Espera un momento antes de '
            'volver a intentarlo.',
      ),
      (503, 'MIGRATION_REQUIRED') => const ApiException(
        type: ApiFailureType.migrationRequired,
        statusCode: 503,
        message:
            'El control de tiempo todavía no '
            'está habilitado.',
      ),
      _ => ApiException(
        type: ApiFailureType.serviceUnavailable,
        statusCode: statusCode,
        message:
            serverMessage ??
            'El servicio de tiempo no está '
                'disponible.',
      ),
    };
  }

  void close() {
    _client.close();
  }
}
