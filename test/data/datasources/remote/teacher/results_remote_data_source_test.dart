import 'dart:convert';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/teacher/results_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ResultsRemoteDataSource', () {
    for (final (scale, max, grade, previousGrade) in [
      ('0-10', '10', 8.55, 8.5),
      ('0-100', '100', 85.51, 85.5),
    ]) {
      test(
        'conserva números, decimales de versiones anteriores y pendientes en escala $scale',
        () async {
          final scores = [
            grade,
            previousGrade.toStringAsFixed(2),
            0,
            '0.00',
            null,
          ];
          final client = MockClient((req) async {
            expect(req.url.path, '/api/v1/teacher/exams/16/results');
            return http.Response(
              jsonEncode({
                'data': {
                  'examen': {'id': 16, 'nombre': 'POO', 'escala': scale},
                  'resultados': [
                    for (final (index, score) in scores.indexed)
                      {
                        'intento_id': index + 5,
                        'alumno_id': index + 23,
                        'nombre': 'A',
                        'estado': 'finalizado',
                        'calificadas': score == null ? 4 : 5,
                        'total_preguntas': 5,
                        'calificacion': score,
                        'completo': score != null,
                      },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          });

          final ds = ResultsRemoteDataSource(client: client);
          final result = await ds.fetchExamResults(examId: 16);
          expect(result.examId, 16);
          expect(result.maxScore, max);
          expect(result.attempts.map((attempt) => attempt.grade), [
            grade,
            previousGrade,
            0,
            0,
            null,
          ]);
          expect(result.gradedAttempts, 4);
          expect(result.awaitingGrading, 1);
          expect(result.average, (grade + previousGrade) / 4);
        },
      );
    }

    test('401 lanza invalidCredentials', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'No autorizado'}),
          401,
          headers: {'content-type': 'application/json'},
        ),
      );
      final ds = ResultsRemoteDataSource(client: client);
      expect(
        () => ds.fetchExamResults(examId: 16),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiFailureType.invalidCredentials,
          ),
        ),
      );
    });
  });
}
