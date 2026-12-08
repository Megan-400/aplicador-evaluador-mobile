import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/data/models/student_dashboard_model.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/student_dashboard.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/student_dashboard_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/load_student_dashboard.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/student_dashboard_controller.dart';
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
    StudentDashboard dashboard = emptyStudentDashboard,
    VoidCallback? onSignOut,
    Future<bool> Function()? onRefreshDashboard,
    StudentDashboardController? controller,
  }) async {
    final dependencies = _buildShellDependencies();

    addTearDown(dependencies.dispose);

    Widget shell() => StudentAppShell(
      dashboard: controller?.dashboard ?? dashboard,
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
      timedFinishAttemptController: dependencies.timedFinishAttemptController,
      onRefreshDashboard:
          controller?.refresh ?? onRefreshDashboard ?? () async => true,
      isRefreshingDashboard: controller?.isLoading ?? false,
      dashboardErrorMessage: () => null,
      onSignOut: onSignOut ?? () {},
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: controller == null
            ? shell()
            : ListenableBuilder(
                listenable: controller,
                builder: (_, _) => shell(),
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

  for (final (state, score, expected) in [
    ('final', 0, '0 / 10'),
    ('aproximado', 8.5, 'Provisional'),
    ('en_revision', 7, 'En revisión'),
    ('sin_publicar', 7, 'Sin publicar'),
    ('sin_vinculo', 7, 'No hay un resultado vinculado a este examen.'),
  ]) {
    testWidgets('Ver resultado usa el ID del examen: $state', (tester) async {
      final dashboard = StudentDashboardModel.fromJson({
        'data': {
          'alumno': {'id': 1, 'grupo_id': 1},
          'examenes': [
            for (final id in [21, 22])
              {
                'id': id,
                'nombre': 'Parcial',
                'materia': 'Álgebra',
                'estado': 'completado',
                'total_preguntas': 1,
                'duracion_segundos': 60,
              },
          ],
          'entregas':
              [
                    // El ID del intento vecino coincide a propósito con el del examen.
                    {
                      'id': 21,
                      'examen_id': 22,
                      'estado': 'final',
                      'calificacion': 10,
                    },
                    {
                      'id': 81,
                      if (state != 'sin_vinculo') 'examen_id': 21,
                      'estado': state == 'sin_vinculo' ? 'final' : state,
                      'calificacion': score,
                    },
                  ]
                  .map(
                    (row) => {
                      ...row,
                      'nombre': 'Parcial',
                      'materia': 'Álgebra',
                      'escala': '0-10',
                    },
                  )
                  .toList(),
        },
      });
      await buildShell(tester, dashboard: dashboard);
      await tester.tap(navigationDestination('Exámenes'));
      await tester.pumpAndSettle();
      final button = find.text('Ver resultado').first;
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Resultado del examen'), findsOneWidget);
      expect(find.text(expected), findsOneWidget);
      expect(find.text('10 / 10'), findsNothing);
      expect(find.text('7 / 10'), findsNothing);
      expect(find.byKey(const Key('start-exam-button')), findsNothing);
      if (state == 'aproximado') expect(find.text('8.5 / 10'), findsOneWidget);
      if (state == 'sin_vinculo') {
        await tester.tap(find.text('Consultar mis calificaciones'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          2,
        );
      } else {
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          1,
        );
      }
    });
  }

  for (final acceso in ['pestaña', 'detalle', 'actualizar', 'reanudar']) {
    testWidgets('actualiza la entrega pendiente a 8/10 desde $acceso', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _PublishedGradeRepository();
      final controller = StudentDashboardController(
        loadDashboard: LoadStudentDashboard(repository: repository),
      );
      addTearDown(controller.dispose);
      await controller.signIn(accessCode: testStudentCredentials.accessCode);
      await buildShell(tester, controller: controller);

      if (acceso == 'detalle') {
        await tester.tap(navigationDestination('Exámenes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ver resultado'));
      } else {
        await tester.tap(navigationDestination('Calificaciones'));
      }
      await tester.pumpAndSettle();
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.text('8 / 10'), findsNothing);
      final consultas = repository.loads;
      repository.published = true;

      switch (acceso) {
        case 'pestaña':
          await tester.tap(navigationDestination('Inicio'));
          await tester.pumpAndSettle();
          await tester.tap(navigationDestination('Calificaciones'));
        case 'detalle':
          await tester.tap(find.text('Consultar mis calificaciones'));
        case 'actualizar':
          await tester.tap(find.byTooltip('Actualizar calificaciones'));
        case 'reanudar':
          for (final state in [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]) {
            tester.binding.handleAppLifecycleStateChanged(state);
          }
      }
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      expect(find.text('8 / 10'), findsOneWidget);
      expect(find.text('En revisión'), findsNothing);
      await tester.pump(const Duration(minutes: 2));
      expect(repository.loads, consultas + 1);
    });
  }

  testWidgets(
    'avisa si falla la actualización al entrar a Calificaciones y permite reintentar',
    (tester) async {
      var consultas = 0;
      await buildShell(tester, onRefreshDashboard: () async => ++consultas > 1);
      await tester.tap(navigationDestination('Calificaciones'));
      await tester.pumpAndSettle();
      expect(find.text('No fue posible actualizar el portal.'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(consultas, 2);
      expect(
        find.text('El portal se actualizó correctamente.'),
        findsOneWidget,
      );
    },
  );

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

class _PublishedGradeRepository implements StudentDashboardRepository {
  bool published = false;
  int loads = 0;

  @override
  Future<StudentDashboard> load({required String accessCode}) async {
    loads++;
    return StudentDashboardModel.fromJson({
      'data': {
        'alumno': {'id': 1, 'grupo_id': 1},
        'examenes': [
          {
            'id': 42,
            'nombre': 'Capital de Francia',
            'estado': 'completado',
            'total_preguntas': 1,
            'duracion_segundos': 3600,
          },
        ],
        'entregas': [
          {
            'id': 96,
            'examen_id': 42,
            'nombre': 'Capital de Francia',
            'estado': published ? 'final' : 'en_revision',
            'calificacion': published ? 8 : null,
            'escala': '0-10',
          },
        ],
      },
    });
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
