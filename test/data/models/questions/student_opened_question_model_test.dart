import 'package:aplicador_evaluador_mobile/data/models/questions/student_opened_question_model.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentOpenedQuestionModel', () {
    test('convierte una pregunta abierta del contrato v2', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'abierta',
            'enunciado': 'Explica el concepto de herencia.',
            'tiempo_segundos': 60,
            'opciones': null,
          },
        ),
      );

      expect(result.question.id, 25);
      expect(result.question.sectionId, 3);

      expect(result.question.type, StudentQuestionType.open);

      expect(result.question.prompt, 'Explica el concepto de herencia.');

      expect(result.question.timeSeconds, 60);

      expect(result.question.options, isEmpty);

      expect(result.question.matchingPairs, isEmpty);

      expect(result.question.matchingColumns, isNull);

      expect(result.time.attemptId, 17);
      expect(result.time.questionId, 25);

      expect(result.time.hasOpenedQuestion, isTrue);

      expect(result.time.canAnswer, isTrue);

      expect(
        result.time.effectiveDeadline,
        DateTime.parse('2026-12-01T13:01:00-06:00'),
      );

      expect(result.canAnswer, isTrue);
    });

    test('convierte una pregunta de opcion multiple '
        'con opciones expresadas como mapa', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          questionDurationSeconds: 45,
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'opcion_multiple',
            'enunciado': 'Selecciona la respuesta correcta.',
            'tiempo_segundos': 45,
            'opciones': <String, String>{
              'A': 'Primera respuesta posible',
              'B': 'Segunda respuesta posible',
              'C': 'Tercera respuesta posible',
            },
          },
        ),
      );

      final question = result.question;

      expect(question.type, StudentQuestionType.multipleChoice);

      expect(question.options, hasLength(3));

      expect(question.options[0].value, 'A');

      expect(question.options[0].label, 'Primera respuesta posible');

      expect(question.options[1].value, 'B');

      expect(question.options[1].label, 'Segunda respuesta posible');

      expect(question.options[2].value, 'C');

      expect(question.options[2].label, 'Tercera respuesta posible');

      expect(question.matchingColumns, isNull);

      expect(
        result.time.effectiveDeadline,
        DateTime.parse('2026-12-01T13:00:45-06:00'),
      );
    });

    test('convierte una pregunta de opcion multiple '
        'con opciones expresadas como lista', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'opcion_multiple',
            'enunciado': 'Selecciona una opcion.',
            'tiempo_segundos': 60,
            'opciones': <Map<String, dynamic>>[
              <String, dynamic>{
                'valor': 'A',
                'etiqueta': 'Respuesta extensa A',
              },
              <String, dynamic>{'value': 'B', 'label': 'Respuesta extensa B'},
              <String, dynamic>{'valor': 'C', 'texto': 'Respuesta extensa C'},
            ],
          },
        ),
      );

      final options = result.question.options;

      expect(options, hasLength(3));

      expect(options.map((option) => option.value), <String>['A', 'B', 'C']);

      expect(options.map((option) => option.label), <String>[
        'Respuesta extensa A',
        'Respuesta extensa B',
        'Respuesta extensa C',
      ]);
    });

    test('convierte una pregunta de programacion', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          questionDurationSeconds: 120,
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'programacion',
            'enunciado':
                'Escribe una funcion que sume '
                'dos numeros enteros.',
            'tiempo_segundos': 120,
            'opciones': null,
          },
        ),
      );

      expect(result.question.type, StudentQuestionType.programming);

      expect(
        result.question.prompt,
        'Escribe una funcion que sume '
        'dos numeros enteros.',
      );

      expect(result.question.timeSeconds, 120);

      expect(result.question.options, isEmpty);

      expect(result.question.matchingColumns, isNull);
    });

    test('convierte una relacion de columnas v2 '
        'sin emparejar las listas por indice', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'relacion_columnas',
            'enunciado':
                'Relaciona cada concepto '
                'con su definicion.',
            'tiempo_segundos': 60,
            'opciones': <String, dynamic>{
              'izquierda': <String>['Variable', 'Constante', 'Funcion'],
              'derecha': <String>[
                'Bloque reutilizable de codigo',
                'Valor que no cambia',
                'Valor que puede modificarse',
              ],
            },
          },
        ),
      );

      final question = result.question;
      final columns = question.matchingColumns;

      expect(question.type, StudentQuestionType.matching);

      expect(columns, isNotNull);

      expect(columns?.leftItems, <String>['Variable', 'Constante', 'Funcion']);

      expect(columns?.rightOptions, <String>[
        'Bloque reutilizable de codigo',
        'Valor que no cambia',
        'Valor que puede modificarse',
      ]);

      // El cliente no debe formar pares correctos
      // mediante la posicion de ambas listas.
      expect(question.matchingPairs, isEmpty);
    });

    test('conserva una respuesta guardada '
        'en la raiz de data', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          savedAnswer: 'Respuesta confirmada',
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'abierta',
            'enunciado': 'Describe el concepto.',
            'tiempo_segundos': 60,
            'opciones': null,
          },
        ),
      );

      expect(result.savedAnswer, 'Respuesta confirmada');
    });

    test('permite una respuesta guardada nula', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'abierta',
            'enunciado': 'Describe el concepto.',
            'tiempo_segundos': 60,
            'opciones': null,
          },
        ),
      );

      expect(result.savedAnswer, isNull);
    });

    test('permite una respuesta guardada '
        'dentro de la pregunta', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'abierta',
            'enunciado': 'Describe el concepto.',
            'tiempo_segundos': 60,
            'opciones': null,
            'respuesta_guardada': 'Respuesta heredada',
          },
        ),
      );

      expect(result.savedAnswer, 'Respuesta heredada');
    });

    test('prioriza la respuesta guardada de data '
        'sobre la almacenada en la pregunta', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          savedAnswer: 'Respuesta principal',
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'abierta',
            'enunciado': 'Describe el concepto.',
            'tiempo_segundos': 60,
            'opciones': null,
            'respuesta_guardada': 'Respuesta interna',
          },
        ),
      );

      expect(result.savedAnswer, 'Respuesta principal');
    });

    test('marca como bloqueada una pregunta '
        'que el servidor no permite responder', () {
      final result = StudentOpenedQuestionModel.fromJson(
        _validResponse(
          canAnswer: false,
          question: <String, dynamic>{
            'examen_pregunta_id': 25,
            'apartado_id': 3,
            'tipo': 'abierta',
            'enunciado': 'Describe el concepto.',
            'tiempo_segundos': 60,
            'opciones': null,
          },
        ),
      );

      expect(result.time.canAnswer, isFalse);
      expect(result.canAnswer, isFalse);
    });

    test('rechaza una respuesta sin pregunta', () {
      final response = _validResponse(
        question: <String, dynamic>{
          'examen_pregunta_id': 25,
          'apartado_id': 3,
          'tipo': 'abierta',
          'enunciado': 'Describe el concepto.',
          'tiempo_segundos': 60,
          'opciones': null,
        },
      );

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data.remove('pregunta');

      expect(
        () => StudentOpenedQuestionModel.fromJson(<String, dynamic>{
          'data': data,
        }),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('pregunta abierta'),
          ),
        ),
      );
    });

    test('rechaza un plazo asociado con '
        'una pregunta diferente', () {
      final response = _validResponse(
        question: <String, dynamic>{
          'examen_pregunta_id': 25,
          'apartado_id': 3,
          'tipo': 'abierta',
          'enunciado': 'Describe el concepto.',
          'tiempo_segundos': 60,
          'opciones': null,
        },
      );

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['examen_pregunta_id'] = 99;

      expect(
        () => StudentOpenedQuestionModel.fromJson(<String, dynamic>{
          'data': data,
        }),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('no corresponde a la pregunta'),
          ),
        ),
      );
    });

    test('rechaza un tipo de pregunta desconocido', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'tipo_desconocido',
              'enunciado': 'Pregunta invalida.',
              'tiempo_segundos': 60,
              'opciones': null,
            },
          ),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('Tipo de pregunta desconocido'),
          ),
        ),
      );
    });

    test('rechaza una opcion multiple '
        'sin opciones', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'opcion_multiple',
              'enunciado': 'Selecciona una opcion.',
              'tiempo_segundos': 60,
              'opciones': const <Object>[],
            },
          ),
        ),
        throwsFormatException,
      );
    });

    test('rechaza una relacion sin '
        'columna izquierda', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'relacion_columnas',
              'enunciado': 'Relaciona los conceptos.',
              'tiempo_segundos': 60,
              'opciones': <String, dynamic>{
                'izquierda': const <String>[],
                'derecha': const <String>['Definicion'],
              },
            },
          ),
        ),
        throwsFormatException,
      );
    });

    test('rechaza una relacion sin '
        'columna derecha', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'relacion_columnas',
              'enunciado': 'Relaciona los conceptos.',
              'tiempo_segundos': 60,
              'opciones': <String, dynamic>{
                'izquierda': const <String>['Concepto'],
                'derecha': const <String>[],
              },
            },
          ),
        ),
        throwsFormatException,
      );
    });

    test('rechaza elementos duplicados '
        'en la columna izquierda', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'relacion_columnas',
              'enunciado': 'Relaciona los conceptos.',
              'tiempo_segundos': 60,
              'opciones': <String, dynamic>{
                'izquierda': const <String>['Variable', 'Variable'],
                'derecha': const <String>['Definicion 1', 'Definicion 2'],
              },
            },
          ),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('duplicados'),
          ),
        ),
      );
    });

    test('rechaza opciones duplicadas '
        'en la columna derecha', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'relacion_columnas',
              'enunciado': 'Relaciona los conceptos.',
              'tiempo_segundos': 60,
              'opciones': <String, dynamic>{
                'izquierda': const <String>['Variable', 'Constante'],
                'derecha': const <String>['Definicion', 'Definicion'],
              },
            },
          ),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('duplicadas'),
          ),
        ),
      );
    });

    test('rechaza una relacion cuyas opciones '
        'no son un objeto', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'relacion_columnas',
              'enunciado': 'Relaciona los conceptos.',
              'tiempo_segundos': 60,
              'opciones': const <String>['Variable', 'Constante'],
            },
          ),
        ),
        throwsFormatException,
      );
    });

    test('rechaza un enunciado vacio', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'abierta',
              'enunciado': '   ',
              'tiempo_segundos': 60,
              'opciones': null,
            },
          ),
        ),
        throwsFormatException,
      );
    });

    test('rechaza un identificador de '
        'pregunta invalido', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 0,
              'apartado_id': 3,
              'tipo': 'abierta',
              'enunciado': 'Pregunta invalida.',
              'tiempo_segundos': 60,
              'opciones': null,
            },
          ),
        ),
        throwsFormatException,
      );
    });

    test('rechaza un tiempo negativo', () {
      expect(
        () => StudentOpenedQuestionModel.fromJson(
          _validResponse(
            question: <String, dynamic>{
              'examen_pregunta_id': 25,
              'apartado_id': 3,
              'tipo': 'abierta',
              'enunciado': 'Pregunta invalida.',
              'tiempo_segundos': -1,
              'opciones': null,
            },
          ),
        ),
        throwsFormatException,
      );
    });
  });
}

Map<String, dynamic> _validResponse({
  required Map<String, dynamic> question,
  int questionDurationSeconds = 60,
  bool canAnswer = true,
  String? savedAnswer,
}) {
  final data = <String, dynamic>{
    'intento_id': 17,
    'estado': 'en_progreso',
    'control_por_pregunta': true,
    'servidor_ahora': '2026-12-01T13:00:00-06:00',
    'fecha_limite': '2026-12-01T14:00:00-06:00',
    'examen_pregunta_id': 25,
    'primer_acceso': '2026-12-01T13:00:00-06:00',
    'pregunta_fecha_limite': _questionDeadline(questionDurationSeconds),
    'puede_responder': canAnswer,
    'pregunta': question,
  };

  if (savedAnswer != null) {
    data['respuesta_guardada'] = savedAnswer;
  }

  return <String, dynamic>{'data': data};
}

String _questionDeadline(int durationSeconds) {
  final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

  return serverNow.add(Duration(seconds: durationSeconds)).toIso8601String();
}
