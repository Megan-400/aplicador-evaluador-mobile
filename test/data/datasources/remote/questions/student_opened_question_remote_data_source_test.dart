import 'dart:convert';

import 'package:aplicador_evaluador_mobile/data/datasources/remote/questions/student_opened_question_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('abre una pregunta mediante el contrato v2', () async {
    late Uri receivedUri;
    late Map<String, dynamic> receivedBody;

    final source = StudentOpenedQuestionRemoteDataSource(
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
              'servidor_ahora': '2026-12-01T13:00:00-06:00',
              'fecha_limite': '2026-12-01T14:00:00-06:00',
              'examen_pregunta_id': 25,
              'primer_acceso': '2026-12-01T13:00:00-06:00',
              'pregunta_fecha_limite': '2026-12-01T13:01:00-06:00',
              'puede_responder': true,
              'pregunta': {
                'examen_pregunta_id': 25,
                'apartado_id': 3,
                'tipo': 'abierta',
                'enunciado': 'Describe el concepto.',
                'tiempo_segundos': 60,
              },
              'respuesta_guardada': 'Respuesta anterior',
            },
          }),
          200,
        );
      }),
    );

    final result = await source.open(
      sessionToken: 'token-sintetico',
      questionId: 25,
    );

    expect(receivedUri.path, '/api/v2/student/attempts/open-question');

    expect(receivedBody, {
      'token_sesion': 'token-sintetico',
      'examen_pregunta_id': 25,
    });

    expect(result.question.id, 25);
    expect(result.question.prompt, 'Describe el concepto.');
    expect(result.time.questionId, 25);
    expect(result.time.canAnswer, isTrue);
    expect(result.savedAnswer, 'Respuesta anterior');

    source.close();
  });
}
