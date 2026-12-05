import 'package:aplicador_evaluador_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

    // La pantalla de acceso PIN ya no es el home.
    expect(
      find.byKey(const Key('student-access-code-field')),
      findsNothing,
    );
  });

  testWidgets(
    'el botón Docente abre el placeholder del módulo docente',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('role-card-teacher')));
      await tester.pumpAndSettle();

      expect(find.text('Próximamente'), findsOneWidget);
    },
  );

  testWidgets(
    'el botón Alumno abre la pantalla de acceso PIN',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('role-card-student')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('student-access-code-field')),
        findsOneWidget,
      );
    },
  );
}