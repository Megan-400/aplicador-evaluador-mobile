import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam_results.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/group.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/student.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/teacher.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/exams_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/groups_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/results_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/teacher/get_teacher_summary.dart';
import 'package:aplicador_evaluador_mobile/presentation/navigation/teacher_app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  Future<void> pumpShell(WidgetTester tester) async {
    final groups = _EmptyGroups();
    final exams = _EmptyExams();
    final results = _EmptyResults();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: TeacherAppShell(
          teacher: const Teacher(id: '1', name: 'Megan', email: 'm@x.com'),
          groupsRepository: groups,
          examsRepository: exams,
          resultsRepository: results,
          getTeacherSummary: GetTeacherSummary(
            groupsRepository: groups,
            examsRepository: exams,
            resultsRepository: results,
          ),
          onLogout: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra la pestaña Inicio al abrir', (tester) async {
    await pumpShell(tester);

    final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(nav.selectedIndex, 0);
    expect(find.text('Hola, Megan'), findsOneWidget);
  });

  testWidgets('navega a Grupos', (tester) async {
    await pumpShell(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Grupos'),
      ),
    );
    await tester.pumpAndSettle();

    final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(nav.selectedIndex, 1);
    // Ya no hay placeholder; ahora es la pantalla real con su AppBar.
    expect(find.widgetWithText(AppBar, 'Grupos'), findsWidgets);
  });

  testWidgets('navega a Exámenes', (tester) async {
    await pumpShell(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Exámenes'),
      ),
    );
    await tester.pumpAndSettle();

    final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(nav.selectedIndex, 2);
  });

  testWidgets('navega a Resultados', (tester) async {
    await pumpShell(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Resultados'),
      ),
    );
    await tester.pumpAndSettle();

    final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(nav.selectedIndex, 3);
  });
}
