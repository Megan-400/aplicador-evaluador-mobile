import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/role_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    VoidCallback? onStudentTap,
    VoidCallback? onTeacherTap,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: RoleSelectionScreen(
          onStudentTap: onStudentTap ?? () {},
          onTeacherTap: onTeacherTap ?? () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra las dos opciones de perfil', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Selecciona tu perfil'), findsOneWidget);
    expect(find.byKey(const Key('role-card-teacher')), findsOneWidget);
    expect(find.byKey(const Key('role-card-student')), findsOneWidget);
    expect(find.text('Docente'), findsOneWidget);
    expect(find.text('Alumno'), findsOneWidget);
  });

  testWidgets('invoca onTeacherTap al tocar Docente', (tester) async {
    var called = false;
    await pumpScreen(tester, onTeacherTap: () => called = true);

    await tester.tap(find.byKey(const Key('role-card-teacher')));
    await tester.pumpAndSettle();

    expect(called, isTrue);
  });

  testWidgets('invoca onStudentTap al tocar Alumno', (tester) async {
    var called = false;
    await pumpScreen(tester, onStudentTap: () => called = true);

    await tester.tap(find.byKey(const Key('role-card-student')));
    await tester.pumpAndSettle();

    expect(called, isTrue);
  });

  testWidgets('funciona con el tema oscuro', (tester) async {
    await pumpScreen(tester, themeMode: ThemeMode.dark);

    final context = tester.element(find.byType(RoleSelectionScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
