import 'package:aplicador_evaluador_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/auth_session.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/auth_repository.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });
  testWidgets('inicia en la selección de perfil', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Portal BigBitByte'), findsOneWidget);
    expect(find.text('Selecciona tu perfil'), findsOneWidget);
    expect(
      find.text('Elige cómo quieres ingresar a BigBitByte.'),
      findsOneWidget,
    );

    expect(find.byKey(const Key('role-card-teacher')), findsOneWidget);
    expect(find.byKey(const Key('role-card-student')), findsOneWidget);
    expect(find.text('Docente'), findsOneWidget);
    expect(find.text('Alumno'), findsOneWidget);

    expect(find.byKey(const Key('student-access-code-field')), findsNothing);
  });

  testWidgets('el botón Alumno abre la pantalla de acceso PIN', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('role-card-student')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('student-access-code-field')), findsOneWidget);
  });

  testWidgets('el botón Docente abre el login del docente', (tester) async {
    await tester.pumpWidget(
      MyApp(teacherAuthRepository: _FakeEmptyAuthRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('role-card-teacher')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('teacher-email-field')), findsOneWidget);
    expect(find.text('Portal del docente'), findsWidgets);
  });

  testWidgets(
    'al tocar Alumno desde role selector, se abre el login del alumno',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('role-card-student')));
      await tester.pump();
      // _clearTeacherSession() es async, esperamos dos frames.
      await tester.pump();

      expect(
        find.byKey(const Key('student-access-code-field')),
        findsOneWidget,
      );
    },
  );
}

class _FakeEmptyAuthRepository implements AuthRepository {
  @override
  Future<AuthSession> login({required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<void> logout() async {}
}
