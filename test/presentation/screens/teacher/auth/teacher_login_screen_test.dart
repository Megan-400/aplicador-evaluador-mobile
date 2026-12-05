import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/auth_session.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/teacher.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/auth_repository.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/teacher/auth/teacher_login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.failure});

  final Object? failure;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    if (failure != null) throw failure!;
    return AuthSession(
      accessToken: 'AT',
      refreshToken: 'RT',
      teacher: Teacher(id: '1', name: 'Megan', email: email),
    );
  }

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<void> logout() async {}
}

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    AuthRepository? repository,
    ValueChanged<AuthSession>? onLoggedIn,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: TeacherLoginScreen(
          authRepository: repository ?? _FakeAuthRepository(),
          onLoggedIn: onLoggedIn ?? (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra los campos de correo y contraseña', (tester) async {
    await pumpScreen(tester);

    expect(find.byKey(const Key('teacher-email-field')), findsOneWidget);
    expect(find.byKey(const Key('teacher-password-field')), findsOneWidget);
    expect(
      find.byKey(const Key('teacher-login-submit-button')),
      findsOneWidget,
    );
    expect(find.text('Portal del docente'), findsOneWidget);
  });

  testWidgets('valida correo malformado', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(
      find.byKey(const Key('teacher-email-field')),
      'no-es-correo',
    );
    await tester.enterText(
      find.byKey(const Key('teacher-password-field')),
      'pass',
    );
    await tester.tap(find.byKey(const Key('teacher-login-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('El correo no es válido.'), findsOneWidget);
  });

  testWidgets('llama onLoggedIn con éxito', (tester) async {
    AuthSession? captured;
    await pumpScreen(tester, onLoggedIn: (s) => captured = s);

    await tester.enterText(
      find.byKey(const Key('teacher-email-field')),
      'x@y.com',
    );
    await tester.enterText(
      find.byKey(const Key('teacher-password-field')),
      'pass',
    );
    await tester.tap(find.byKey(const Key('teacher-login-submit-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(captured?.teacher.name, 'Megan');
  });

  testWidgets('funciona en tema oscuro', (tester) async {
    await pumpScreen(tester, themeMode: ThemeMode.dark);

    final ctx = tester.element(find.byType(TeacherLoginScreen));
    expect(Theme.of(ctx).brightness, Brightness.dark);
  });

  testWidgets('muestra el error cuando el login falla', (tester) async {
    await pumpScreen(
      tester,
      repository: _FakeAuthRepository(
        failure: const ApiException(
          type: ApiFailureType.invalidCredentials,
          statusCode: 401,
          message: 'Correo o contraseña incorrectos.',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('teacher-email-field')),
      'x@y.com',
    );
    await tester.enterText(
      find.byKey(const Key('teacher-password-field')),
      'wrong',
    );
    await tester.tap(find.byKey(const Key('teacher-login-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });
}
