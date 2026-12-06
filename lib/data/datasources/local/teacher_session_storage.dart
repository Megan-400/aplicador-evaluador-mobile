import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/teacher/auth_session_model.dart';
import '../../models/teacher/teacher_model.dart';

/// Persistencia de la sesión del docente.
abstract interface class TeacherSessionStorage {
  Future<void> save(AuthSessionModel session);

  Future<AuthSessionModel?> read();

  Future<String?> readAccessToken();

  Future<void> clear();
}

/// Implementación con almacenamiento cifrado del dispositivo.
class SecureTeacherSessionStorage implements TeacherSessionStorage {
  SecureTeacherSessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'teacher_access_token';
  static const _refreshKey = 'teacher_refresh_token';
  static const _teacherKey = 'teacher_profile';

  final FlutterSecureStorage _storage;

  @override
  Future<void> save(AuthSessionModel session) async {
    final teacher = TeacherModel.fromEntity(session.teacher);

    await _storage.write(key: _accessKey, value: session.accessToken);
    await _storage.write(key: _refreshKey, value: session.refreshToken);
    await _storage.write(key: _teacherKey, value: jsonEncode(teacher.toJson()));
  }

  @override
  Future<AuthSessionModel?> read() async {
    try {
      final access = await _storage.read(key: _accessKey);
      final refresh = await _storage.read(key: _refreshKey);
      final teacher = await _storage.read(key: _teacherKey);

      if (access == null || refresh == null || teacher == null) {
        return null;
      }

      return AuthSessionModel(
        accessToken: access,
        refreshToken: refresh,
        teacher: TeacherModel.fromJson(
          jsonDecode(teacher) as Map<String, dynamic>,
        ),
      );
    } catch (_) {
      try {
        await clear();
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _teacherKey);
  }
}
