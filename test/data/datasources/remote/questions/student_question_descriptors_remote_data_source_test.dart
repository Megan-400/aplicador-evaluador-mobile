import 'dart:convert';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/questions/student_question_descriptors_remote_data_source.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('StudentQuestionDescriptorsRemoteDataSource', () {
    test('carga los descriptores mediante el contrato v2', () async {
      late http.Request receivedRequest;
      late Map<String, dynamic> receivedBody;

      final client = MockClient((request) async {
        receivedRequest = request;

        receivedBody = Map<String, dynamic>.from(
          jsonDecode(request.body) as Map,
        );

        return _jsonResponse(_validDescriptorsResponse(), 200);
      });

      final source = StudentQuestionDescriptorsRemoteDataSource(client: client);

      addTearDown(source.close);

      final result = await source.load(sessionToken: 'token-sintetico');

      expect(receivedRequest.method, 'POST');

      expect(receivedRequest.url.path, '/api/v2/student/attempts/questions');

      expect(receivedRequest.headers['Accept'], 'application/json');

      expect(receivedRequest.headers['Content-Type'], 'application/json');

      expect(receivedBody, <String, dynamic>{
        'token_sesion': 'token-sintetico',
      });

      expect(result.examName, 'Evaluación parcial');

      expect(result.contractVersion, 2);

      expect(result.requiresOpeningQuestion, isTrue);

      expect(result.controlledPerQuestion, isTrue);

      expect(result.questions, hasLength(2));

      final firstQuestion = result.questions.first;

      expect(firstQuestion.id, 25);
      expect(firstQuestion.sectionId, 3);
      expect(firstQuestion.position, 1);

      expect(firstQuestion.type, StudentQuestionType.open);

      expect(firstQuestion.timeSeconds, 60);

      final secondQuestion = result.questions.last;

      expect(secondQuestion.id, 26);
      expect(secondQuestion.sectionId, 3);
      expect(secondQuestion.position, 2);

      expect(secondQuestion.type, StudentQuestionType.multipleChoice);

      expect(secondQuestion.timeSeconds, 45);

      expect(result.savedAnswers, <int, String>{26: 'B'});

      expect(result.savedAnswers.containsKey(25), isFalse);

      expect(result.savedAnswers[26], 'B');
    });

    test('acepta indicadores booleanos compatibles '
        'con el contrato de base de datos', () async {
      final response = _validDescriptorsResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      final time = Map<String, dynamic>.from(data['tiempo']! as Map);

      time['control_por_pregunta'] = 1;

      data['tiempo'] = time;
      data['requiere_abrir_pregunta'] = 'true';

      final source = _buildSource(
        statusCode: 200,
        body: <String, dynamic>{'data': data},
      );

      addTearDown(source.close);

      final result = await source.load(sessionToken: 'token-sintetico');

      expect(result.controlledPerQuestion, isTrue);

      expect(result.requiresOpeningQuestion, isTrue);
    });

    test('permite una colección sin respuestas previas', () async {
      final response = _validDescriptorsResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['respuestas'] = <String, String>{};

      final source = _buildSource(
        statusCode: 200,
        body: <String, dynamic>{'data': data},
      );

      addTearDown(source.close);

      final result = await source.load(sessionToken: 'token-sintetico');

      expect(result.savedAnswers, isEmpty);
    });

    test('convierte HTTP 403 en examen no disponible', () async {
      final source = _buildSource(
        statusCode: 403,
        body: <String, dynamic>{
          'code': 'EXAM_UNAVAILABLE',
          'message': 'El intento ya no está disponible.',
        },
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.type,
                'type',
                ApiFailureType.examUnavailable,
              )
              .having((error) => error.statusCode, 'statusCode', 403)
              .having(
                (error) => error.message,
                'message',
                'El intento ya no está disponible.',
              ),
        ),
      );
    });

    test('convierte ATTEMPT_CLOSED en examen no disponible', () async {
      final source = _buildSource(
        statusCode: 409,
        body: <String, dynamic>{
          'code': 'ATTEMPT_CLOSED',
          'message': 'El examen ya fue entregado.',
        },
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.type,
                'type',
                ApiFailureType.examUnavailable,
              )
              .having((error) => error.statusCode, 'statusCode', 409),
        ),
      );
    });

    test('convierte HTTP 422 en error de validación', () async {
      final source = _buildSource(
        statusCode: 422,
        body: <String, dynamic>{
          'message': 'La sesión del intento no es válida.',
        },
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.type, 'type', ApiFailureType.validation)
              .having((error) => error.statusCode, 'statusCode', 422),
        ),
      );
    });

    test('convierte REQUEST_FAILED en solicitud fallida', () async {
      final source = _buildSource(
        statusCode: 422,
        body: <String, dynamic>{
          'code': 'REQUEST_FAILED',
          'message': 'No fue posible consultar las preguntas.',
        },
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.type,
                'type',
                ApiFailureType.requestFailed,
              )
              .having((error) => error.statusCode, 'statusCode', 422)
              .having(
                (error) => error.message,
                'message',
                'No fue posible consultar las preguntas.',
              ),
        ),
      );
    });

    test('convierte HTTP 429 en límite de solicitudes', () async {
      final source = _buildSource(
        statusCode: 429,
        body: <String, dynamic>{'message': 'Demasiadas solicitudes.'},
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.type, 'type', ApiFailureType.rateLimited)
              .having((error) => error.statusCode, 'statusCode', 429),
        ),
      );
    });

    test('convierte MIGRATION_REQUIRED '
        'en migración pendiente', () async {
      final source = _buildSource(
        statusCode: 503,
        body: <String, dynamic>{
          'code': 'MIGRATION_REQUIRED',
          'message':
              'El contrato v2 todavía '
              'no está habilitado.',
        },
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.type,
                'type',
                ApiFailureType.migrationRequired,
              )
              .having((error) => error.statusCode, 'statusCode', 503),
        ),
      );
    });

    test('convierte una respuesta sin tiempo '
        'en respuesta inválida', () async {
      final response = _validDescriptorsResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data.remove('tiempo');

      final source = _buildSource(
        statusCode: 200,
        body: <String, dynamic>{'data': data},
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.type,
                'type',
                ApiFailureType.invalidResponse,
              )
              .having(
                (error) => error.message,
                'message',
                contains('estado temporal'),
              ),
        ),
      );
    });

    test('convierte una respuesta sin preguntas '
        'en respuesta inválida', () async {
      final response = _validDescriptorsResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data.remove('preguntas');

      final source = _buildSource(
        statusCode: 200,
        body: <String, dynamic>{'data': data},
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiFailureType.invalidResponse,
          ),
        ),
      );
    });

    test('convierte una pregunta inválida '
        'en respuesta inválida', () async {
      final response = _validDescriptorsResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['preguntas'] = <Object>[
        <String, dynamic>{
          'apartado_id': 3,
          'tipo': 'abierta',
          'tiempo_segundos': 60,
        },
      ];

      final source = _buildSource(
        statusCode: 200,
        body: <String, dynamic>{'data': data},
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiFailureType.invalidResponse,
          ),
        ),
      );
    });

    test('convierte respuestas guardadas inválidas '
        'en respuesta inválida', () async {
      final response = _validDescriptorsResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['respuestas'] = <String, String>{
        'identificador-invalido': 'Respuesta',
      };

      final source = _buildSource(
        statusCode: 200,
        body: <String, dynamic>{'data': data},
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiFailureType.invalidResponse,
          ),
        ),
      );
    });

    test('convierte JSON que no es objeto '
        'en respuesta inválida', () async {
      final source = StudentQuestionDescriptorsRemoteDataSource(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode(<String>['respuesta', 'inválida']),
            200,
            headers: const {'content-type': 'application/json'},
          );
        }),
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiFailureType.invalidResponse,
          ),
        ),
      );
    });

    test('convierte JSON mal formado '
        'en respuesta inválida', () async {
      final source = StudentQuestionDescriptorsRemoteDataSource(
        client: MockClient((request) async {
          return http.Response(
            '{json-incompleto',
            200,
            headers: const {'content-type': 'application/json'},
          );
        }),
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiFailureType.invalidResponse,
          ),
        ),
      );
    });

    test('convierte un error desconocido '
        'en servicio no disponible', () async {
      final source = _buildSource(
        statusCode: 500,
        body: <String, dynamic>{'message': 'Error sintético del servicio.'},
      );

      addTearDown(source.close);

      await expectLater(
        source.load(sessionToken: 'token-sintetico'),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.type,
                'type',
                ApiFailureType.serviceUnavailable,
              )
              .having((error) => error.statusCode, 'statusCode', 500)
              .having(
                (error) => error.message,
                'message',
                'Error sintético del servicio.',
              ),
        ),
      );
    });
  });
}

StudentQuestionDescriptorsRemoteDataSource _buildSource({
  required int statusCode,
  required Map<String, dynamic> body,
}) {
  return StudentQuestionDescriptorsRemoteDataSource(
    client: MockClient((request) async {
      return _jsonResponse(body, statusCode);
    }),
  );
}

http.Response _jsonResponse(Object body, int statusCode) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _validDescriptorsResponse() {
  return <String, dynamic>{
    'data': <String, dynamic>{
      'nombre': 'Evaluación parcial',
      'version_contrato': 2,
      'requiere_abrir_pregunta': true,
      'respuestas': <String, String>{'26': 'B'},
      'tiempo': <String, dynamic>{
        'intento_id': 17,
        'estado': 'en_progreso',
        'control_por_pregunta': true,
        'servidor_ahora': '2026-12-01T13:00:00-06:00',
        'fecha_limite': '2026-12-01T14:00:00-06:00',
        'examen_pregunta_id': null,
        'primer_acceso': null,
        'pregunta_fecha_limite': null,
        'puede_responder': false,
      },
      'preguntas': <Map<String, dynamic>>[
        <String, dynamic>{
          'examen_pregunta_id': 25,
          'apartado_id': 3,
          'tipo': 'abierta',
          'tiempo_segundos': 60,
        },
        <String, dynamic>{
          'examen_pregunta_id': 26,
          'apartado_id': 3,
          'tipo': 'opcion_multiple',
          'tiempo_segundos': 45,
        },
      ],
    },
  };
}
