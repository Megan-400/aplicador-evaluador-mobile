import 'dart:convert';

import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_matching_pair.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/student/attempt/widgets/matching_question_field.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_matching_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pairs = [
    StudentMatchingPair(left: 'a | b', right: 'Operador OR'),
    StudentMatchingPair(left: 'a & b', right: 'Operador AND'),
  ];

  testWidgets('muestra los elementos de ambas relaciones', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MatchingQuestionField(
            questionId: 3,
            pairs: pairs,
            initialAnswer: '',
            onChanged: _ignoreAnswer,
          ),
        ),
      ),
    );

    expect(find.text('a | b'), findsOneWidget);
    expect(find.text('a & b'), findsOneWidget);
  });

  testWidgets('actualiza una relación seleccionada', (tester) async {
    String? answer;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchingQuestionField(
            questionId: 3,
            pairs: pairs,
            initialAnswer: '',
            onChanged: (value) {
              answer = value;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey<String>('matching-3-0')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Operador OR').last);
    await tester.pumpAndSettle();

    final decoded = jsonDecode(answer!) as Map;

    expect(decoded['a | b'], 'Operador OR');
  });

  testWidgets('restaura las relaciones iniciales', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MatchingQuestionField(
            questionId: 3,
            pairs: pairs,
            initialAnswer: '{"a | b":"Operador OR"}',
            onChanged: _ignoreAnswer,
          ),
        ),
      ),
    );

    final dropdown = tester.widget<DropdownButtonFormField<String>>(
      find.byKey(const ValueKey<String>('matching-3-0')),
    );

    expect(dropdown.initialValue, 'Operador OR');
  });

  testWidgets('permite seleccionar relaciones extensas '
      'en una pantalla móvil estrecha', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    String? answer;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: MatchingQuestionField(
              questionId: 25,
              columns: const StudentMatchingColumns(
                leftItems: [
                  'Concepto con una descripción '
                      'suficientemente extensa',
                  'Segundo concepto',
                ],
                rightOptions: [
                  'Opción derecha extensa que '
                      'debe poder visualizarse',
                  'Segunda opción',
                ],
              ),
              initialAnswer: '',
              onChanged: (value) {
                answer = value;
              },
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('matching-25-0')));

    await tester.pumpAndSettle();

    await tester.tap(
      find
          .text(
            'Opción derecha extensa que '
            'debe poder visualizarse',
          )
          .last,
    );

    await tester.pumpAndSettle();

    expect(answer, contains('Concepto con una descripción'));

    expect(answer, contains('Opción derecha extensa'));

    expect(tester.takeException(), isNull);
  });

  testWidgets('serializa varias relaciones como un mapa JSON', (tester) async {
    String answer = '';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MatchingQuestionField(
              questionId: 25,
              columns: const StudentMatchingColumns(
                leftItems: <String>['Variable', 'Constante'],
                rightOptions: <String>['Valor modificable', 'Valor fijo'],
              ),
              initialAnswer: '',
              onChanged: (value) {
                answer = value;
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey<String>('matching-25-0')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Valor modificable').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('matching-25-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Valor fijo').last);
    await tester.pumpAndSettle();

    expect(jsonDecode(answer), <String, dynamic>{
      'Variable': 'Valor modificable',
      'Constante': 'Valor fijo',
    });

    expect(tester.takeException(), isNull);
  });

  testWidgets('restaura una respuesta de relación guardada', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchingQuestionField(
            questionId: 25,
            columns: const StudentMatchingColumns(
              leftItems: <String>['Variable'],
              rightOptions: <String>['Valor modificable', 'Valor fijo'],
            ),
            initialAnswer: jsonEncode(<String, String>{
              'Variable': 'Valor modificable',
            }),
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final dropdown = tester.widget<DropdownButtonFormField<String>>(
      find.byKey(const ValueKey<String>('matching-25-0')),
    );

    expect(dropdown.initialValue, 'Valor modificable');
  });

  testWidgets('separa visualmente cada relación '
      'y sus opciones', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: MatchingQuestionField(
              questionId: 25,
              columns: const StudentMatchingColumns(
                leftItems: <String>['Variable', 'Constante'],
                rightOptions: <String>['Valor modificable', 'Valor fijo'],
              ),
              initialAnswer: '',
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('matching-item-25-0')),
      findsOneWidget,
    );

    expect(
      find.byKey(const ValueKey<String>('matching-item-25-1')),
      findsOneWidget,
    );

    expect(find.text('0 de 2 relaciones seleccionadas'), findsOneWidget);

    expect(find.text('Respuesta pendiente'), findsNWidgets(2));

    expect(tester.takeException(), isNull);
  });
}

void _ignoreAnswer(String value) {}
