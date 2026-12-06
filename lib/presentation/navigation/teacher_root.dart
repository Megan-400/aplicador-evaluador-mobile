import 'package:flutter/material.dart';

import '../../data/repositories/teacher/auth_repository_impl.dart';
import '../../data/repositories/teacher/exams_repository_impl.dart';
import '../../data/repositories/teacher/groups_repository_impl.dart';
import '../../data/repositories/teacher/results_repository_impl.dart';
import '../../domain/entities/teacher/auth_session.dart';
import '../../domain/repositories/teacher/auth_repository.dart';
import '../../domain/repositories/teacher/exams_repository.dart';
import '../../domain/repositories/teacher/groups_repository.dart';
import '../../domain/repositories/teacher/results_repository.dart';
import '../../domain/usecases/teacher/get_teacher_summary.dart';
import '../screens/teacher/auth/teacher_login_screen.dart';
import 'teacher_app_shell.dart';

class TeacherRoot extends StatefulWidget {
  const TeacherRoot({
    this.authRepository,
    this.groupsRepository,
    this.examsRepository,
    this.resultsRepository,
    this.getTeacherSummary,
    super.key,
  });

  final AuthRepository? authRepository;
  final GroupsRepository? groupsRepository;
  final ExamsRepository? examsRepository;
  final ResultsRepository? resultsRepository;
  final GetTeacherSummary? getTeacherSummary;

  @override
  State<TeacherRoot> createState() => _TeacherRootState();
}

class _TeacherRootState extends State<TeacherRoot> {
  late final AuthRepository _authRepository;
  late final GroupsRepository _groupsRepository;
  late final ExamsRepository _examsRepository;
  late final ResultsRepository _resultsRepository;
  late final GetTeacherSummary _getTeacherSummary;

  AuthSession? _session;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? AuthRepositoryImpl();

    _groupsRepository =
        widget.groupsRepository ??
        GroupsRepositoryImpl(
          accessTokenProvider: _authRepository.readAccessToken,
        );
    _examsRepository =
        widget.examsRepository ??
        ExamsRepositoryImpl(
          accessTokenProvider: _authRepository.readAccessToken,
        );
    _resultsRepository =
        widget.resultsRepository ??
        ResultsRepositoryImpl(
          accessTokenProvider: _authRepository.readAccessToken,
        );

    _getTeacherSummary =
        widget.getTeacherSummary ??
        GetTeacherSummary(
          groupsRepository: _groupsRepository,
          examsRepository: _examsRepository,
          resultsRepository: _resultsRepository,
        );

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

    return PopScope(
      canPop: false,
      child: TeacherAppShell(
        teacher: session.teacher,
        groupsRepository: _groupsRepository,
        examsRepository: _examsRepository,
        resultsRepository: _resultsRepository,
        getTeacherSummary: _getTeacherSummary,
        onLogout: _onLogout,
      ),
    );
  }
}
