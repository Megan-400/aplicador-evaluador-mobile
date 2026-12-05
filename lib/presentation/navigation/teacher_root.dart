import 'package:flutter/material.dart';

import '../../data/repositories/teacher/auth_repository_impl.dart';
import '../../domain/entities/teacher/auth_session.dart';
import '../../domain/repositories/teacher/auth_repository.dart';
import '../screens/teacher/auth/teacher_login_screen.dart';

class TeacherRoot extends StatefulWidget {
  const TeacherRoot({this.authRepository, super.key});

  final AuthRepository? authRepository;

  @override
  State<TeacherRoot> createState() => _TeacherRootState();
}

class _TeacherRootState extends State<TeacherRoot> {
  late final AuthRepository _authRepository;
  AuthSession? _session;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? AuthRepositoryImpl();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    AuthSession? session;
    try {
      session = await _authRepository.restoreSession();
    } catch (_) {
      session = null;
    }

    if (!mounted) return;
    setState(() {
      _session = session;
      _loading = false;
    });
  }

  void _onLoggedIn(AuthSession session) {
    setState(() => _session = session);
  }

  Future<void> _onLogout() async {
    await _authRepository.logout();
    if (!mounted) return;
    setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final session = _session;

    if (session == null) {
      return TeacherLoginScreen(
        authRepository: _authRepository,
        onLoggedIn: _onLoggedIn,
      );
    }

    return _TeacherPlaceholder(
      teacherName: session.teacher.name,
      onLogout: _onLogout,
    );
  }
}

/// Placeholder hasta HU-MOV-020 (panel del docente).
class _TeacherPlaceholder extends StatelessWidget {
  const _TeacherPlaceholder({
    required this.teacherName,
    required this.onLogout,
  });

  final String teacherName;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Portal del docente'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                '¡Bienvenido, $teacherName!',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Tu panel estará disponible en una próxima actualización.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
