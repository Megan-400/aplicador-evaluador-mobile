import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/presentation/navigation/student_app_shell.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/enrollment/create_student_enrollment.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/enrollment/student_enrollment.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/enrollment/student_enrollment_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures/student_attempt_fixture.dart';
import '../../support/fixtures/student_dashboard_fixture.dart';
import '../../support/fixtures/timed_exam_questions_fixture.dart';

void main() {
  Future<void> buildShell(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
    VoidCallback? onSignOut,
    Future<bool> Function()? onRefreshDashboard,
  }) async {
    final dependencies = _buildShellDependencies();

    addTearDown(dependencies.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: StudentAppShell(
          dashboard: emptyStudentDashboard,
          credentials: testStudentCredentials,
          createEnrollment: CreateStudentEnrollment(
            repository: _FakeEnrollmentRepository(),
          ),
          startAttemptController: dependencies.startAttemptController,
          questionsController: dependencies.questionsController,
          timedQuestionsController:
              dependencies.timedDependencies.questionsController,
          saveAnswersController: dependencies.saveAnswersController,
          timedSaveAnswersController: dependencies.timedSaveAnswersController,
          finishAttemptController: dependencies.finishAttemptController,
          timedFinishAttemptController:
              dependencies.timedFinishAttemptController,
          // 👇 Acepta el callback opcional (default: siempre true).
          onRefreshDashboard: onRefreshDashboard ?? () async => true,
          dashboardErrorMessage: () => null,
          onSignOut: onSignOut ?? () {},
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Finder navigationDestination(String label) {
    return find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );
  }

  testWidgets('muestra Inicio como destino inicial', (tester) async {
    await buildShell(tester);

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 0);

    expect(find.text('Portal del alumno'), findsOneWidget);

    expect(
      find.text(
        'Consulta tus actividades y '
        'accesos principales.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('permite navegar a Exámenes', (tester) async {
    await buildShell(tester);

    await tester.tap(navigationDestination('Exámenes'));

    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 1);

    expect(find.text('Sin exámenes disponibles'), findsOneWidget);
  });

  testWidgets('permite navegar a Calificaciones', (tester) async {
    await buildShell(tester);

    await tester.tap(navigationDestination('Calificaciones'));

    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 2);

    expect(find.text('Sin calificaciones disponibles'), findsOneWidget);
  });

  testWidgets('permite navegar a Mis grupos', (tester) async {
    await buildShell(tester);

    await tester.tap(navigationDestination('Mis grupos'));

    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 3);

    expect(find.text('Sin grupos asociados'), findsOneWidget);
  });

  testWidgets('abre Exámenes desde la estadística '
      'Por realizar', (tester) async {
    await buildShell(tester);

    final pendingStatistic = find.byKey(const Key('pending-exams-statistic'));

    expect(pendingStatistic, findsOneWidget);

    await tester.tap(pendingStatistic);

    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 1);

    expect(find.text('Sin exámenes disponibles'), findsOneWidget);
  });

  testWidgets('abre Calificaciones desde la '
      'estadística Entregados', (tester) async {
    await buildShell(tester);

    await tester.tap(find.byKey(const Key('completed-exams-statistic')));

    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 2);

    expect(find.text('Sin calificaciones disponibles'), findsOneWidget);
  });

  testWidgets('abre Mis grupos desde la '
      'estadística correspondiente', (tester) async {
    await buildShell(tester);

    await tester.tap(find.byKey(const Key('registered-groups-statistic')));

    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 3);

    expect(find.text('Sin grupos asociados'), findsOneWidget);
  });

  testWidgets('funciona con el tema oscuro', (tester) async {
    await buildShell(tester, themeMode: ThemeMode.dark);

    final context = tester.element(find.byType(StudentAppShell));

    final theme = Theme.of(context);

    expect(theme.brightness, Brightness.dark);

    expect(find.byType(NavigationBar), findsOneWidget);

    expect(find.text('Portal del alumno'), findsOneWidget);

    expect(
      find.text(
        'Consulta tus actividades y '
        'accesos principales.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cancela el cierre de sesión del alumno', (tester) async {
    var signedOut = false;

    await buildShell(
      tester,
      onSignOut: () {
        signedOut = true;
      },
    );

    await tester.tap(find.byTooltip('Perfil'));

    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('student-sign-out-button')));

    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);

    expect(
      find.byKey(const Key('confirm-student-sign-out-button')),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));

    await tester.pumpAndSettle();

    expect(signedOut, isFalse);

    // El diálogo ya no debe existir.
    expect(find.byType(AlertDialog), findsNothing);

    // La confirmación pertenece exclusivamente al diálogo.
    expect(
      find.byKey(const Key('confirm-student-sign-out-button')),
      findsNothing,
    );

    // El alumno permanece en la pantalla de perfil.
    expect(find.byKey(const Key('student-sign-out-button')), findsOneWidget);
  });

  testWidgets('confirma el cierre de sesión '
      'del alumno', (tester) async {
    var signedOut = false;

    await buildShell(
      tester,
      onSignOut: () {
        signedOut = true;
      },
    );

    await tester.tap(find.byTooltip('Perfil'));

    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('student-sign-out-button')));

    await tester.pumpAndSettle();

    expect(find.text('Cerrar sesión'), findsWidgets);

    await tester.tap(find.byKey(const Key('confirm-student-sign-out-button')));

    await tester.pumpAndSettle();

    expect(signedOut, isTrue);
  });

  testWidgets('refresca el dashboard al tocar el tab "Exámenes"', (
    tester,
  ) async {
    var refreshCalls = 0;
    await buildShell(
      tester,
      onRefreshDashboard: () async {
        refreshCalls++;
        return true;
      },
    );

    await tester.tap(navigationDestination('Exámenes'));
    await tester.pumpAndSettle();

    expect(refreshCalls, 1);
  });

  testWidgets('refresca el dashboard al volver a la app', (tester) async {
    var refreshCalls = 0;
    await buildShell(
      tester,
      onRefreshDashboard: () async {
        refreshCalls++;
        return true;
      },
    );

    // Simula que la app vuelve a primer plano.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(refreshCalls, 1);
  });
}

_ShellTestDependencies _buildShellDependencies() {
  final startAttemptController = buildTestStartAttemptController();

  final questionsController = buildTestQuestionsController();

  // Controlador de respuestas v1.
  final saveAnswersController = buildTestSaveAnswersController();

  // Controlador independiente para respuestas v2.
  final timedSaveAnswersController = buildTestSaveAnswersController();

  // Controlador de entrega v1.
  final finishAttemptController = buildTestFinishAttemptController();

  // Controlador independiente para entrega v2.
  final timedFinishAttemptController = buildTestFinishAttemptController();

  final timedDependencies = buildTestTimedExamDependencies();

  return _ShellTestDependencies(
    startAttemptController: startAttemptController,
    questionsController: questionsController,
    saveAnswersController: saveAnswersController,
    timedSaveAnswersController: timedSaveAnswersController,
    finishAttemptController: finishAttemptController,
    timedFinishAttemptController: timedFinishAttemptController,
    timedDependencies: timedDependencies,
  );
}

class _ShellTestDependencies {
  const _ShellTestDependencies({
    required this.startAttemptController,
    required this.questionsController,
    required this.saveAnswersController,
    required this.timedSaveAnswersController,
    required this.finishAttemptController,
    required this.timedFinishAttemptController,
    required this.timedDependencies,
  });

  final dynamic startAttemptController;
  final dynamic questionsController;
  final dynamic saveAnswersController;
  final dynamic timedSaveAnswersController;
  final dynamic finishAttemptController;
  final dynamic timedFinishAttemptController;

  final TestTimedExamDependencies timedDependencies;

  void dispose() {
    startAttemptController.dispose();
    questionsController.dispose();

    saveAnswersController.dispose();
    timedSaveAnswersController.dispose();

    finishAttemptController.dispose();
    timedFinishAttemptController.dispose();

    timedDependencies.dispose();
  }
}

class _FakeEnrollmentRepository implements StudentEnrollmentRepository {
  @override
  Future<StudentEnrollment> create({
    required String groupFolio,
    required String studentName,
    String? accessCode,
  }) async {
    return StudentEnrollment(
      studentId: 23,
      groupId: 1,
      subject: 'Matemáticas',
      studentName: studentName,
      status: 'inscrito',
      mode: accessCode != null ? 'reingreso' : 'nuevo',
      credentialVersion: 1,
      accessCode: accessCode ?? 'ABCD27',
    );
  }
}
