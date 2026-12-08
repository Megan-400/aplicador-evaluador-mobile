import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/enrollment/student_enrollment.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/student_dashboard.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/enrollment/student_enrollment_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/student_dashboard_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/enrollment/create_student_enrollment.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/load_student_dashboard.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/student/access/student_access_screen.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/student/enrollment/student_enrollment_screen.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/enrollment/student_enrollment_controller.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/student_dashboard_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<_Dependencies> buildScreen(
    WidgetTester tester, {
    StudentDashboardRepository? dashboardRepository,
    StudentEnrollmentRepository? enrollmentRepository,
    ThemeMode themeMode = ThemeMode.light,
    bool openFromHome = false,
  }) async {
    final resolvedDashboardRepository =
        dashboardRepository ?? _SuccessDashboardRepository();
    final resolvedEnrollmentRepository =
        enrollmentRepository ?? _SuccessEnrollmentRepository();

    final dashboardController = StudentDashboardController(
      loadDashboard: LoadStudentDashboard(
        repository: resolvedDashboardRepository,
      ),
    );

    final enrollmentController = StudentEnrollmentController(
      createEnrollment: CreateStudentEnrollment(
        repository: resolvedEnrollmentRepository,
      ),
    );

    addTearDown(dashboardController.dispose);
    addTearDown(enrollmentController.dispose);

    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    final access = StudentAccessScreen(
      controller: dashboardController,
      enrollmentController: enrollmentController,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: openFromHome ? const Scaffold(body: Text('Portal')) : access,
        initialRoute: openFromHome ? '/acceso' : '/',
        routes: {if (openFromHome) '/acceso': (_) => access},
      ),
    );

    await tester.pumpAndSettle();

    return _Dependencies(
      dashboardController: dashboardController,
      enrollmentController: enrollmentController,
      dashboardRepository: resolvedDashboardRepository,
      enrollmentRepository: resolvedEnrollmentRepository,
    );
  }

  testWidgets('muestra el campo del PIN y el botón de ingreso', (tester) async {
    await buildScreen(tester);

    expect(find.byKey(const Key('student-access-code-field')), findsOneWidget);
    expect(find.byKey(const Key('student-access-button')), findsOneWidget);
    expect(
      find.byKey(const Key('student-access-new-user-button')),
      findsOneWidget,
    );
    // Ya no existen los widgets del flujo de folio previo.
    expect(find.byKey(const Key('student-folio-field')), findsNothing);
    expect(find.byKey(const Key('student-access-mode-selector')), findsNothing);
  });

  testWidgets('normaliza el PIN mientras se escribe', (tester) async {
    await buildScreen(tester);

    await tester.enterText(
      find.byKey(const Key('student-access-code-field')),
      'abcd27',
    );
    await tester.pump();

    final field = tester.widget<TextFormField>(
      find.byKey(const Key('student-access-code-field')),
    );
    expect(field.controller?.text, 'ABCD27');
  });

  testWidgets('ingresa con el PIN personal', (tester) async {
    final repository = _SuccessDashboardRepository();
    final dependencies = await buildScreen(
      tester,
      dashboardRepository: repository,
    );

    await tester.enterText(
      find.byKey(const Key('student-access-code-field')),
      'abcd27',
    );
    await tester.pump();

    final accessButton = find.byKey(const Key('student-access-button'));
    await tester.ensureVisible(accessButton);
    await tester.tap(accessButton);
    await tester.pumpAndSettle();

    expect(repository.callCount, 1);
    expect(repository.receivedAccessCode, 'ABCD27');
    expect(dependencies.dashboardController.dashboard, isNotNull);
  });

  testWidgets('muestra el error de PIN inválido', (tester) async {
    await buildScreen(
      tester,
      dashboardRepository: _FailureDashboardRepository(),
    );

    await tester.enterText(
      find.byKey(const Key('student-access-code-field')),
      'ABCD27',
    );
    await tester.pump();

    final accessButton = find.byKey(const Key('student-access-button'));
    await tester.ensureVisible(accessButton);
    await tester.tap(accessButton);
    await tester.pumpAndSettle();

    expect(find.text('El código personal no es válido.'), findsOneWidget);
  });

  testWidgets('abre el diálogo de folio al tocar "Crear mi perfil"', (
    tester,
  ) async {
    await buildScreen(tester);

    await tester.tap(find.byKey(const Key('student-access-new-user-button')));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byKey(const Key('new-user-folio-field')), findsOneWidget);
    expect(find.byKey(const Key('new-user-qr-button')), findsOneWidget);
    expect(find.byKey(const Key('new-user-continue-button')), findsOneWidget);
  });

  testWidgets('valida el folio del diálogo antes de continuar', (tester) async {
    await buildScreen(tester);

    await tester.tap(find.byKey(const Key('student-access-new-user-button')));
    await tester.pumpAndSettle();

    var continueButton = tester.widget<ElevatedButton>(
      find.byKey(const Key('new-user-continue-button')),
    );
    expect(continueButton.onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('new-user-folio-field')),
      'grupo1',
    );
    await tester.pump();

    continueButton = tester.widget<ElevatedButton>(
      find.byKey(const Key('new-user-continue-button')),
    );
    expect(continueButton.onPressed, isNotNull);
  });

  testWidgets('navega al enrollment screen con folio válido', (tester) async {
    await buildScreen(tester);

    await tester.tap(find.byKey(const Key('student-access-new-user-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('new-user-folio-field')),
      'grupo1',
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('new-user-continue-button')));
    await tester.pumpAndSettle();

    expect(find.byType(StudentEnrollmentScreen), findsOneWidget);
    // El folio se normaliza a mayúsculas antes de pasar al enrollment.
    expect(find.text('GRUPO1'), findsWidgets);
  });

  testWidgets('el alta abre el portal sin volver a pedir el PIN', (
    tester,
  ) async {
    final deps = await buildScreen(tester, openFromHome: true);
    Future<void> tap(String key) async {
      final button = find.byKey(Key(key));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tap('student-access-new-user-button');
    await tester.enterText(
      find.byKey(const Key('new-user-folio-field')),
      'GRUPO1',
    );
    await tester.pump();
    await tap('new-user-continue-button');
    await tester.enterText(
      find.byKey(const Key('student-enrollment-name-field')),
      'Ana López',
    );
    await tap('create-student-profile-button');
    await tap('enrollment-code-acknowledgement');
    await tap('continue-after-enrollment-button');

    expect(deps.dashboardController.status, StudentDashboardStatus.success);
    expect(find.byType(StudentAccessScreen), findsNothing);
    expect(find.text('Portal'), findsOneWidget);
  });

  testWidgets('funciona con el tema oscuro', (tester) async {
    await buildScreen(tester, themeMode: ThemeMode.dark);

    final context = tester.element(find.byType(StudentAccessScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}

class _Dependencies {
  const _Dependencies({
    required this.dashboardController,
    required this.enrollmentController,
    required this.dashboardRepository,
    required this.enrollmentRepository,
  });

  final StudentDashboardController dashboardController;
  final StudentEnrollmentController enrollmentController;
  final StudentDashboardRepository dashboardRepository;
  final StudentEnrollmentRepository enrollmentRepository;
}

class _SuccessDashboardRepository implements StudentDashboardRepository {
  int callCount = 0;
  String? receivedAccessCode;

  @override
  Future<StudentDashboard> load({required String accessCode}) async {
    callCount++;
    receivedAccessCode = accessCode;

    return const StudentDashboard(
      student: StudentProfile(
        id: 17,
        name: 'Ana María Pérez',
        selectedGroupId: 4,
      ),
      groups: [],
      exams: [],
      grades: [],
    );
  }
}

class _FailureDashboardRepository implements StudentDashboardRepository {
  @override
  Future<StudentDashboard> load({required String accessCode}) {
    throw const ApiException(
      type: ApiFailureType.invalidCredentials,
      statusCode: 401,
      message: 'El código personal no es válido.',
    );
  }
}

class _SuccessEnrollmentRepository implements StudentEnrollmentRepository {
  @override
  Future<StudentEnrollment> create({
    required String groupFolio,
    required String studentName,
    String? accessCode,
  }) async {
    return StudentEnrollment(
      studentId: 17,
      groupId: 4,
      subject: 'Historia',
      studentName: studentName,
      status: 'inscrito',
      mode: 'nuevo',
      credentialVersion: 1,
      accessCode: 'ABCD27',
    );
  }
}
