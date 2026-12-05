import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../models/teacher/auth_session_model.dart';

/// Autenticación del docente contra la API.
class AuthRemoteDataSource {
  AuthRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/login'),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'password': password,
            }),
          )
          .timeout(ApiConfig.timeout);

      final body = _decodeBody(response.body);

      if (response.statusCode == 200) {
        return AuthSessionModel.fromLoginJson(body);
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
    } on FormatException {
      throw const ApiException(
        type: ApiFailureType.invalidResponse,
        message: 'La respuesta del servidor no es válida.',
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
      401 || 422 => ApiException(
        type: ApiFailureType.invalidCredentials,
        statusCode: statusCode,
        message: message ?? 'Correo o contraseña incorrectos.',
      ),
      403 => ApiException(
        type: ApiFailureType.invalidCredentials,
        statusCode: 403,
        message: message ?? 'Tu cuenta no está registrada como docente.',
      ),
      429 => ApiException(
        type: ApiFailureType.rateLimited,
        statusCode: 429,
        message:
            message ??
            'Demasiados intentos. Espera un minuto e inténtalo de nuevo.',
      ),
      500 || 503 => ApiException(
        type: ApiFailureType.serviceUnavailable,
        statusCode: statusCode,
        message:
            message ?? 'El servicio no está disponible. Inténtalo más tarde.',
      ),
      _ => ApiException(
        type: ApiFailureType.requestFailed,
        statusCode: statusCode,
        message: message ?? 'No se pudo iniciar sesión. Inténtalo de nuevo.',
      ),
    };
  }

  void close() {
    _client.close();
  }
}
