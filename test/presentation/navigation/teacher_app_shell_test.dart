import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/group.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/teacher.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/exams_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/groups_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/teacher/get_teacher_summary.dart';
import 'package:aplicador_evaluador_mobile/presentation/navigation/teacher_app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyGroups implements GroupsRepository {
  @override
  Future<List<Group>> getGroups() async => [];
}

class _EmptyExams implements ExamsRepository {
  @override
  Future<List<Exam>> getExams({int? groupId}) async => [];
}

void main() {
  Future<void> pumpShell(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: TeacherAppShell(
          teacher: const Teacher(id: '1', name: 'Megan', email: 'm@x.com'),
          getTeacherSummary: GetTeacherSummary(
            groupsRepository: _EmptyGroups(),
            examsRepository: _EmptyExams(),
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
    expect(find.text('Próximamente'), findsOneWidget);
  });
}
