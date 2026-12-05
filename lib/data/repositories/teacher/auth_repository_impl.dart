import '../../../domain/entities/teacher/auth_session.dart';
import '../../../domain/repositories/teacher/auth_repository.dart';
import '../../datasources/local/teacher_session_storage.dart';
import '../../datasources/remote/teacher/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    AuthRemoteDataSource? remote,
    TeacherSessionStorage? storage,
  }) : _remote = remote ?? AuthRemoteDataSource(),
       _storage = storage ?? SecureTeacherSessionStorage();

  final AuthRemoteDataSource _remote;
  final TeacherSessionStorage _storage;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final session = await _remote.login(email: email, password: password);
    await _storage.save(session);
    return session;
  }

  @override
  Future<AuthSession?> restoreSession() => _storage.read();

  @override
  Future<String?> readAccessToken() => _storage.readAccessToken();

  @override
  Future<void> logout() => _storage.clear();
}
