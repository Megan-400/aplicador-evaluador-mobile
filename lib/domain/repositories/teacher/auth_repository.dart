import '../../entities/teacher/auth_session.dart';

/// Contrato de autenticación del docente.
abstract interface class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<AuthSession?> restoreSession();

  Future<String?> readAccessToken();

  Future<void> logout();
}
