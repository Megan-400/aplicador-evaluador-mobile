import 'package:aplicador_evaluador_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('inicia en el acceso del alumno', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Portal del estudiante'), findsOneWidget);
    expect(find.text('Bienvenido a BigBitByte'), findsOneWidget);
    expect(
      find.text('Un solo PIN para todos tus grupos y resultados.'),
      findsOneWidget,
    );

    expect(find.byKey(const Key('student-access-code-field')), findsOneWidget);
    expect(find.byKey(const Key('student-access-button')), findsOneWidget);
    expect(
      find.byKey(const Key('student-access-new-user-button')),
      findsOneWidget,
    );

    expect(find.text('Folio del grupo'), findsNothing);
    expect(find.text('Continuar'), findsNothing);
  });
}
