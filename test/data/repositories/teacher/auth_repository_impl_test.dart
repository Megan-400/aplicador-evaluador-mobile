import 'package:aplicador_evaluador_mobile/data/datasources/local/teacher_session_storage.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/teacher/auth_remote_data_source.dart';
import 'package:aplicador_evaluador_mobile/data/models/teacher/auth_session_model.dart';
import 'package:aplicador_evaluador_mobile/data/models/teacher/teacher_model.dart';
import 'package:aplicador_evaluador_mobile/data/repositories/teacher/auth_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'dart:convert';

class _InMemoryStorage implements TeacherSessionStorage {
  AuthSessionModel? saved;

  @override
  Future<void> save(AuthSessionModel session) async => saved = session;

  @override
  Future<AuthSessionModel?> read() async => saved;

  @override
  Future<String?> readAccessToken() async => saved?.accessToken;

  @override
  Future<void> clear() async => saved = null;
}

void main() {
  const sessionJson = {
    'access_token': 'AT',
    'refresh_token': 'RT',
    'docente': {'id': 1, 'nombre': 'N', 'correo': 'e@x.com'},
  };

  test('login guarda la sesión', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode(sessionJson),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );

    final storage = _InMemoryStorage();
    final repo = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(client: client),
      storage: storage,
    );

    final session = await repo.login(email: 'a', password: 'b');

    expect(session.accessToken, 'AT');
    expect(storage.saved?.accessToken, 'AT');
  });

  test('restoreSession devuelve la guardada', () async {
    final storage = _InMemoryStorage();
    storage.saved = AuthSessionModel(
      accessToken: 'AT',
      refreshToken: 'RT',
      teacher: const TeacherModel(id: '1', name: 'N', email: 'e@x.com'),
    );

    final repo = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(client: MockClient((_) async => throw 0)),
      storage: storage,
    );

    final restored = await repo.restoreSession();

    expect(restored?.accessToken, 'AT');
  });

  test('logout limpia storage', () async {
    final storage = _InMemoryStorage();
    storage.saved = AuthSessionModel(
      accessToken: 'AT',
      refreshToken: 'RT',
      teacher: const TeacherModel(id: '1', name: 'N', email: 'e@x.com'),
    );

    final repo = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(client: MockClient((_) async => throw 0)),
      storage: storage,
    );

    await repo.logout();

    expect(storage.saved, isNull);
  });
}
