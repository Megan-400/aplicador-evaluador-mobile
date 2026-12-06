import 'teacher.dart';

/// Sesión iniciada del docente.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.teacher,
  });

  final String accessToken;
  final String refreshToken;
  final Teacher teacher;
}
