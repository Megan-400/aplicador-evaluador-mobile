import 'dart:convert';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/questions/student_question_time_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('sincroniza el tiempo mediante el contrato v2', () async {
    late Uri receivedUri;
    late Map<String, dynamic> receivedBody;

    final source = StudentQuestionTimeRemoteDataSource(
      client: MockClient((request) async {
        receivedUri = request.url;

        receivedBody = Map<String, dynamic>.from(
          jsonDecode(request.body) as Map,
        );

        return http.Response(
          jsonEncode({
            'data': {
              'intento_id': 17,
              'estado': 'en_progreso',
              'control_por_pregunta': true,
              'servidor_ahora': '2026-11-30T14:20:00-06:00',
              'fecha_limite': '2026-11-30T14:30:00-06:00',
              'examen_pregunta_id': 25,
              'primer_acceso': '2026-11-30T14:20:00-06:00',
              'pregunta_fecha_limite': '2026-11-30T14:21:00-06:00',
              'puede_responder': true,
            },
          }),
          200,
        );
      }),
    );

    final result = await source.synchronize(sessionToken: 'token-sintetico');

    expect(receivedUri.path, '/api/v2/student/attempts/time');

    expect(receivedBody, {'token_sesion': 'token-sintetico'});

    expect(result.attemptId, 17);
    expect(result.questionId, 25);
    expect(result.canAnswer, isTrue);

    source.close();
  });

  test('convierte una sesión inválida en validación', () async {
    final source = StudentQuestionTimeRemoteDataSource(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'La sesión no es válida.'}),
          422,
        );
      }),
    );

    expect(
      () => source.synchronize(sessionToken: 'token-sintetico'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiFailureType.validation,
        ),
      ),
    );

    source.close();
  });

  test('convierte JSON inválido en respuesta inválida', () async {
    final source = StudentQuestionTimeRemoteDataSource(
      client: MockClient((request) async {
        return http.Response('{}', 200);
      }),
    );

    expect(
      () => source.synchronize(sessionToken: 'token-sintetico'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.type,
          'type',
          ApiFailureType.invalidResponse,
        ),
      ),
    );

    source.close();
  });
}
