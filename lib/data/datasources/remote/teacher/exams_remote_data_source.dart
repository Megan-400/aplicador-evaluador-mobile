import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../models/teacher/exam_model.dart';

class ExamsRemoteDataSource {
  ExamsRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<ExamModel>> fetchExams({
    int? groupId,
    String? accessToken,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/teacher/exams').replace(
        queryParameters: groupId != null ? {'grupo_id': '$groupId'} : null,
      );

      final response = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              if (accessToken != null) 'Authorization': 'Bearer $accessToken',
            },
          )
          .timeout(ApiConfig.timeout);

      final body = _decodeBody(response.body);

      if (response.statusCode == 200) {
        final data = body['data'];
        if (data is! List) {
          throw const FormatException(
            'La lista de exámenes no tiene un formato válido.',
          );
        }
        return data
            .map((item) => ExamModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      throw _exceptionFor(response.statusCode, body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message: 'El servicio tardó demasiado en responder.',
      );
    } on SocketException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message: 'No fue posible conectarse. Revisa tu conexión.',
      );
    } on FormatException catch (error) {
      throw ApiException(
        type: ApiFailureType.invalidResponse,
        message: error.message.isEmpty
            ? 'La respuesta de exámenes no tiene un formato válido.'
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
    final rawMessage = body['message']?.toString().trim() ?? '';
    final message = rawMessage.isEmpty ? null : rawMessage;

    return switch (statusCode) {
      401 || 403 => ApiException(
        type: ApiFailureType.invalidCredentials,
        statusCode: statusCode,
        message: message ?? 'Tu sesión expiró. Inicia sesión de nuevo.',
      ),
      429 => ApiException(
        type: ApiFailureType.rateLimited,
        statusCode: 429,
        message: message ?? 'Demasiadas solicitudes. Espera un momento.',
      ),
      _ => ApiException(
        type: ApiFailureType.serviceUnavailable,
        statusCode: statusCode,
        message:
            message ??
            'No se pudieron cargar los exámenes. Inténtalo de nuevo.',
      ),
    };
  }

  void close() => _client.close();
}
