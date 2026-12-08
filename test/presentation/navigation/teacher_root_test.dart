import 'package:aplicador_evaluador_mobile/domain/entities/teacher/auth_session.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam_results.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/group.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/student.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/teacher.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/auth_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/exams_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/groups_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/results_repository.dart';
import 'package:aplicador_evaluador_mobile/presentation/navigation/teacher_root.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _LoggedInAuth implements AuthRepository {
  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<AuthSession?> restoreSession() async => const AuthSession(
    accessToken: 'AT',
    refreshToken: 'RT',
    teacher: Teacher(id: '1', name: 'Megan', email: 'm@x.com'),
  );

  @override
  Future<String?> readAccessToken() async => 'AT';

  @override
  Future<void> logout() async {}
}

class _EmptyGroups extends Fake implements GroupsRepository {
  @override
  Future<List<Group>> getGroups() async => [];

  @override
  Future<List<Student>> getStudents(int groupId) async => const [];
}

class _EmptyExams implements ExamsRepository {
  @override
  Future<List<Exam>> getExams({int? groupId}) async => [];
}

class _EmptyResults implements ResultsRepository {
  @override
  Future<ExamResults> getExamResults(int examId) async {
    return const ExamResults(
      examId: 0,
      examName: '',
      scale: '0-10',
      attempts: [],
    );
  }
}

void main() {
  testWidgets('con sesión activa, PopScope bloquea el back', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherRoot(
          authRepository: _LoggedInAuth(),
          groupsRepository: _EmptyGroups(),
          examsRepository: _EmptyExams(),
          resultsRepository: _EmptyResults(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verificar que existe PopScope con canPop=false.
    final popScopeFinder = find.byType(PopScope);
    expect(popScopeFinder, findsOneWidget);

    final popScope = tester.widget<PopScope>(popScopeFinder);
    expect(popScope.canPop, isFalse);
  });
}
