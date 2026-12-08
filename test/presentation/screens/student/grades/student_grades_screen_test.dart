import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/data/models/student_dashboard_model.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/student_grade_summary.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/student/grades/student_grades_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /*
   * Datos sintéticos utilizados exclusivamente por las pruebas.
   *
   * No forman parte de la aplicación ni aparecen durante su ejecución normal.
   */
  final grades = [
    StudentGradeSummary(
      id: 'grade-1',
      examTitle: 'Evaluación parcial',
      subject: 'Matemáticas',
      score: 8.5,
      maximumScore: 10,
      result: StudentGradeResult.passed,
      publishedAt: DateTime(2026, 11, 1),
    ),
    StudentGradeSummary(
      id: 'grade-2',
      examTitle: 'Evaluación final',
      subject: 'Programación',
      score: 5,
      maximumScore: 10,
      result: StudentGradeResult.notPassed,
      publishedAt: DateTime(2026, 11, 5),
    ),
  ];

  Future<void> buildScreen(
    WidgetTester tester, {
    List<StudentGradeSummary> gradeList = const [],
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: Scaffold(body: StudentGradesScreen(grades: gradeList)),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('muestra el estado vacío sin calificaciones', (tester) async {
    await buildScreen(tester);

    expect(find.text('Sin calificaciones disponibles'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
  });

  testWidgets('muestra las calificaciones recibidas', (tester) async {
    await buildScreen(tester, gradeList: grades);

    final firstGrade = find.text('Evaluación parcial');

    await tester.dragUntilVisible(
      firstGrade,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );

    expect(firstGrade, findsOneWidget);
    expect(find.text('Matemáticas'), findsOneWidget);

    final secondGrade = find.text('Evaluación final');

    await tester.dragUntilVisible(
      secondGrade,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );

    expect(secondGrade, findsOneWidget);
    expect(find.text('Programación'), findsOneWidget);
  });

  testWidgets('distingue las notas publicadas de las pendientes u ocultas', (
    tester,
  ) async {
    final cases = [
      ('Final', '0-10', 'final', '8.55', '8.55 / 10', 'Aprobado'),
      ('Cero', '0-100', 'final', 0, '0 / 100', 'No aprobado'),
      ('Estimada', '0-100', 'aproximado', 85.51, '85.51 / 100', 'Provisional'),
      ('Pendiente', '0-10', 'en_revision', null, null, 'En revisión'),
      ('Oculta', '0-10', 'sin_publicar', null, null, 'Sin publicar'),
    ];
    final dashboard = StudentDashboardModel.fromJson({
      'data': {
        'alumno': {'id': 1, 'grupo_id': 1},
        'entregas': [
          for (final (i, entry) in cases.indexed)
            {
              'id': i + 1,
              'nombre': entry.$1,
              'escala': entry.$2,
              'estado': entry.$3,
              'calificacion': entry.$4,
            },
        ],
      },
    });
    await buildScreen(tester, gradeList: dashboard.grades);
    expect(find.text('3'), findsOneWidget);
    for (final entry in cases) {
      await tester.dragUntilVisible(
        find.text(entry.$1),
        find.byType(Scrollable).first,
        const Offset(0, -200),
      );
      final card = find.ancestor(
        of: find.text(entry.$1),
        matching: find.byType(Card),
      );
      expect(
        find.descendant(of: card, matching: find.text(entry.$6)),
        findsOneWidget,
      );
      final score = find.descendant(
        of: card,
        matching: find.textContaining(' / '),
      );
      if (entry.$5 == null) {
        expect(score, findsNothing);
      } else {
        expect(tester.widget<Text>(score).data, entry.$5);
      }
    }
  });

  testWidgets('filtra calificaciones con la búsqueda', (tester) async {
    await buildScreen(tester, gradeList: grades);

    await tester.enterText(find.byType(TextField), 'Programación');
    await tester.pumpAndSettle();

    expect(find.text('Evaluación parcial'), findsNothing);

    final finalExam = find.text('Evaluación final');

    await tester.dragUntilVisible(
      finalExam,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );

    expect(finalExam, findsOneWidget);
  });

  testWidgets(
    'sin resultados ofrece una sola acción para limpiar los filtros',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await buildScreen(tester, gradeList: grades);

      await tester.enterText(find.byType(TextField), 'Historia');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('student-grades-subject-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Matemáticas').hitTestable().last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('student-grades-result-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aprobado').hitTestable().last);
      await tester.pumpAndSettle();

      expect(find.text('Sin resultados'), findsOneWidget);
      final clear = find.semantics.byLabel('Limpiar filtros');
      expect(clear, findsOne);
      tester.semantics.tap(clear);
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.text('Evaluación parcial'), findsOneWidget);
      expect(find.text('Evaluación final'), findsOneWidget);
      expect(clear, findsNothing);
    },
  );

  testWidgets('funciona con el tema oscuro', (tester) async {
    await buildScreen(tester, gradeList: grades, themeMode: ThemeMode.dark);

    final context = tester.element(find.byType(StudentGradesScreen));

    expect(Theme.of(context).brightness, Brightness.dark);
    expect(find.text('Calificaciones'), findsOneWidget);
  });
}
