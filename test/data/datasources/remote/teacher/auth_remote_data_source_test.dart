import 'dart:convert';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/teacher/auth_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('AuthRemoteDataSource', () {
    test('parsea login exitoso (200)', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/login');
        expect(jsonDecode(request.body), {
          'email': 'x@y.com',
          'password': 'pass',
        });
        return http.Response(
          jsonEncode({
            'access_token': 'AT',
            'refresh_token': 'RT',
            'docente': {'id': 1, 'nombre': 'Megan', 'correo': 'x@y.com'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final ds = AuthRemoteDataSource(client: client);
      final session = await ds.login(email: ' x@Y.com ', password: 'pass');

      expect(session.accessToken, 'AT');
      expect(session.teacher.name, 'Megan');
    });

    test('401 lanza invalidCredentials', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Credenciales inválidas'}),
          401,
          headers: {'content-type': 'application/json'},
        ),
      );

      final ds = AuthRemoteDataSource(client: client);

      expect(
        () => ds.login(email: 'x@y.com', password: 'p'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiFailureType.invalidCredentials,
          ),
        ),
      );
    });

    test('403 lanza invalidCredentials con mensaje de docente', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': ''}),
          403,
          headers: {'content-type': 'application/json'},
        ),
      );

      final ds = AuthRemoteDataSource(client: client);

      expect(
        () => ds.login(email: 'x@y.com', password: 'p'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Tu cuenta no está registrada como docente.',
          ),
        ),
      );
    });
  });
}
