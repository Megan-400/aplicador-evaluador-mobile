import 'dart:convert';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/teacher/results_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ResultsRemoteDataSource', () {
    test('parsea resultados (200)', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/api/v1/teacher/exams/16/results');
        return http.Response(
          jsonEncode({
            'data': {
              'examen': {'id': 16, 'nombre': 'POO', 'escala': '0-10'},
              'resultados': [
                {
                  'intento_id': 5,
                  'alumno_id': 23,
                  'nombre': 'A',
                  'estado': 'finalizado',
                  'calificadas': 5,
                  'total_preguntas': 5,
                  'calificacion': 8.0,
                  'completo': true,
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
      expect(result.attempts, hasLength(1));
    });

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
