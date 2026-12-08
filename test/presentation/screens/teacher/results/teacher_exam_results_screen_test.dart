import 'dart:convert';

import 'package:aplicador_evaluador_mobile/data/datasources/remote/teacher/results_remote_data_source.dart';
import 'package:aplicador_evaluador_mobile/data/repositories/teacher/results_repository_impl.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/teacher/results/teacher_exam_results_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
    'muestra una lista que mezcla nota anterior en texto, cero y pendiente',
    (tester) async {
      const exam = Exam(
        id: 16,
        groupId: 1,
        name: 'Álgebra',
        opensAt: null,
        closesAt: null,
        order: 'fijo',
        scale: '0-10',
        platform: 'ambas',
        isPublished: true,
        resultVisibility: 'final',
      );
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/teacher/exams/16/results');
        return http.Response(
          jsonEncode({
            'data': {
              'examen': {
                'id': exam.id,
                'nombre': exam.name,
                'escala': exam.scale,
              },
              'resultados': [
                for (final (index, grade) in ['8.50', 0, null].indexed)
                  {
                    'intento_id': index + 1,
                    'alumno_id': index + 1,
                    'nombre': 'Alumno ${index + 1}',
                    'estado': 'finalizado',
                    'calificadas': grade == null ? 0 : 1,
                    'total_preguntas': 1,
                    'calificacion': grade,
                    'completo': grade != null,
                  },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: TeacherExamResultsScreen(
            exam: exam,
            subject: 'Matemáticas',
            repository: ResultsRepositoryImpl(
              remoteDataSource: ResultsRemoteDataSource(client: client),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final (student, label) in [
        ('Alumno 1', '8.5'),
        ('Alumno 2', '0'),
        ('Alumno 3', 'Pendiente de calificar'),
      ]) {
        await tester.scrollUntilVisible(find.text(student), 200);
        final card = find.ancestor(
          of: find.text(student),
          matching: find.byType(Card),
        );
        expect(
          find.descendant(of: card, matching: find.text(label)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.text('/ 10')),
          student == 'Alumno 3' ? findsNothing : findsOneWidget,
        );
      }
    },
  );
}
