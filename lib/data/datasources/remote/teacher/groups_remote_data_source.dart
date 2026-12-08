import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_format.dart';
import '../../../models/teacher/group_model.dart';
import '../../../models/teacher/student_model.dart';

class GroupsRemoteDataSource {
  GroupsRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> _headers(String? accessToken) => {
    'Accept': 'application/json',
    if (accessToken != null) 'Authorization': 'Bearer $accessToken',
  };

  Future<List<GroupModel>> fetchGroups({String? accessToken}) {
    return _request(
      _client.get(
        Uri.parse('${ApiConfig.baseUrl}/teacher/groups'),
        headers: _headers(accessToken),
      ),
      (data) => _parseList(data, GroupModel.fromJson, 'grupos'),
    );
  }

  Future<GroupModel> updateEndDate({
    required int groupId,
    required DateTime? endDate,
    String? accessToken,
  }) {
    return _request(
      _client.patch(
        Uri.parse('${ApiConfig.baseUrl}/teacher/groups/$groupId/vigencia'),
        headers: {..._headers(accessToken), 'Content-Type': 'application/json'},
        body: jsonEncode({
          'fecha_fin': endDate == null ? null : formatApiCalendarDate(endDate),
        }),
      ),
      (data) {
        if (data is! Map<String, dynamic> || data['id'] != groupId) {
          throw const FormatException(
            'La respuesta no contiene el grupo solicitado.',
          );
        }
        return GroupModel.fromJson(data);
      },
      failureMessage: 'No se pudo actualizar la vigencia. Inténtalo de nuevo.',
    );
  }

  Future<List<StudentModel>> fetchStudents({
    required int groupId,
    String? accessToken,
  }) {
    return _request(
      _client.get(
        Uri.parse('${ApiConfig.baseUrl}/teacher/groups/$groupId/students'),
        headers: _headers(accessToken),
      ),
      (data) => _parseList(data, StudentModel.fromJson, 'alumnos'),
    );
  }

  List<T> _parseList<T>(
    Object? data,
    T Function(Map<String, dynamic>) fromJson,
    String name,
  ) {
    final message = 'La lista de $name no tiene un formato válido.';
    if (data is! List) throw FormatException(message);
    return data.map((item) {
      if (item is! Map<String, dynamic>) throw FormatException(message);
      return fromJson(item);
    }).toList();
  }

  Future<T> _request<T>(
    Future<http.Response> request,
    T Function(Object?) parse, {
    String failureMessage =
        'No se pudieron cargar los grupos. Inténtalo de nuevo.',
  }) async {
    try {
      final response = await request.timeout(ApiConfig.timeout);
      final body = _decodeBody(response.body);
      if (response.statusCode != 200) {
        throw _exceptionFor(
          response.statusCode,
          body ?? const {},
          failureMessage,
        );
      }
      if (body == null) {
        throw const FormatException(
          'La respuesta del servicio no es un objeto JSON válido.',
        );
      }
      return parse(body['data']);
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
        message: error.message,
      );
    } on http.ClientException {
      throw const ApiException(
        type: ApiFailureType.connection,
        message: 'No fue posible comunicarse con el servicio.',
      );
    }
  }

  Map<String, dynamic>? _decodeBody(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  ApiException _exceptionFor(
    int statusCode,
    Map<String, dynamic> body,
    String fallback,
  ) {
    final rawMessage = body['message']?.toString().trim() ?? '';
    final message = rawMessage.isEmpty ? null : rawMessage;

    return switch (statusCode) {
      400 || 422 => ApiException(
        type: ApiFailureType.validation,
        statusCode: statusCode,
        message: message ?? fallback,
      ),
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
        message: message ?? fallback,
      ),
    };
  }

  void close() => _client.close();
}
