import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../models/teacher/group_model.dart';
import '../../../models/teacher/student_model.dart';

class GroupsRemoteDataSource {
  GroupsRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<GroupModel>> fetchGroups({String? accessToken}) async {
    try {
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/teacher/groups'),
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
            'La lista de grupos no tiene un formato válido.',
          );
        }
        return data
            .map((item) => GroupModel.fromJson(item as Map<String, dynamic>))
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
            ? 'La respuesta de grupos no tiene un formato válido.'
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
            message ?? 'No se pudieron cargar los grupos. Inténtalo de nuevo.',
      ),
    };
  }

  Future<List<StudentModel>> fetchStudents({
    required int groupId,
    String? accessToken,
  }) async {
    try {
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/teacher/groups/$groupId/students'),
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
            'La lista de alumnos no tiene un formato válido.',
          );
        }
        return data
            .map((item) => StudentModel.fromJson(item as Map<String, dynamic>))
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
            ? 'La respuesta de alumnos no tiene un formato válido.'
            : error.message,
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message: 'No fue posible comunicarse con el servicio.',
      );
    }
  }

  void close() => _client.close();
}
