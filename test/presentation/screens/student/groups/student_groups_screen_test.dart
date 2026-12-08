import 'dart:ui' show SemanticsAction;

import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/student_group_summary.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/student/groups/student_groups_screen.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/student/groups/join/join_group_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /*
   * Datos sintéticos utilizados exclusivamente durante las pruebas.
   *
   * No forman parte de la aplicación ni aparecen en la ejecución normal.
   */
  const groups = [
    StudentGroupSummary(
      id: 'group-1',
      name: 'Grupo A',
      subject: 'Matemáticas',
      period: '2026-B',
      status: StudentGroupStatus.active,
      folioCode: 'FOLIO123',
      teacherName: 'Docente de prueba',
    ),
    StudentGroupSummary(
      id: 'group-2',
      name: 'Grupo B',
      subject: 'Programación',
      period: '2026-A',
      status: StudentGroupStatus.completed,
      folioCode: 'FOLIO456',
    ),
  ];

  Future<void> buildScreen(
    WidgetTester tester, {
    List<StudentGroupSummary> groupList = const [],
    VoidCallback? onJoinGroup,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: Scaffold(
          body: StudentGroupsScreen(
            groups: groupList,
            onJoinGroup: onJoinGroup,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('muestra el estado vacío sin grupos', (tester) async {
    await buildScreen(tester);

    expect(find.text('Sin grupos asociados'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
  });

  testWidgets('muestra los grupos recibidos', (tester) async {
    await buildScreen(tester, groupList: groups);

    final firstGroup = find.text('Grupo A');

    await tester.dragUntilVisible(
      firstGroup,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );

    expect(firstGroup, findsOneWidget);
    expect(find.text('Matemáticas'), findsOneWidget);
    expect(find.text('Ver grupo'), findsNothing);
    expect(
      tester
          .getSemantics(firstGroup)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );

    final secondGroup = find.text('Grupo B');

    await tester.dragUntilVisible(
      secondGroup,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );

    expect(secondGroup, findsOneWidget);
    expect(find.text('Programación'), findsOneWidget);
  });

  testWidgets('filtra grupos mediante la búsqueda', (tester) async {
    await buildScreen(tester, groupList: groups);

    await tester.enterText(find.byType(TextField), 'Programación');
    await tester.pumpAndSettle();

    expect(find.text('Grupo A'), findsNothing);

    final matchedGroup = find.text('Grupo B');

    await tester.dragUntilVisible(
      matchedGroup,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );

    expect(matchedGroup, findsOneWidget);
  });

  testWidgets('sin coincidencias ofrece una sola acción para limpiar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await buildScreen(tester, groupList: groups);

    await tester.enterText(find.byType(TextField), 'Historia');
    await tester.pumpAndSettle();

    final emptyResult = find.text('Sin resultados');

    await tester.dragUntilVisible(
      emptyResult,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );

    expect(emptyResult, findsOneWidget);
    final clear = find.semantics.byLabel('Limpiar filtros');
    expect(clear, findsOne);
    tester.semantics.tap(clear);
    await tester.pumpAndSettle();
    expect(find.text('Grupo A'), findsOneWidget);
    expect(find.text('Grupo B'), findsOneWidget);
    expect(clear, findsNothing);
  });

  testWidgets('ejecuta la solicitud para unirse a un grupo', (tester) async {
    var calls = 0;

    await buildScreen(
      tester,
      onJoinGroup: () {
        calls++;
      },
    );

    const label = 'Unirse a un grupo';
    final join = find.semantics.byPredicate(
      (node) =>
          (node.label == label || node.tooltip == label) &&
          node.getSemanticsData().hasAction(SemanticsAction.tap),
    );
    expect(join, findsOne);
    tester.semantics.tap(join);
    await tester.pump();

    expect(calls, 1);
  });

  testWidgets('funciona con el tema oscuro', (tester) async {
    await buildScreen(tester, groupList: groups, themeMode: ThemeMode.dark);

    final context = tester.element(find.byType(StudentGroupsScreen));

    expect(Theme.of(context).brightness, Brightness.dark);
    expect(find.text('Mis grupos'), findsOneWidget);
  });

  testWidgets('invoca onSubmitJoin cuando se envía un código', (tester) async {
    String? receivedCode;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudentGroupsScreen(
            groups: const [],
            onSubmitJoin: (code) async {
              receivedCode = code;
              return const JoinGroupResult(
                status: JoinGroupResultStatus.success,
                message: 'ok',
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Unirse a un grupo'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('join-group-code-field')),
      'ABC123',
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('join-group-submit-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(receivedCode, 'ABC123');
  });
}
