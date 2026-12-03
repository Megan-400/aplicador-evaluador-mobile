import 'package:aplicador_evaluador_mobile/data/models/questions/student_exam_question_descriptors_model.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentExamQuestionDescriptorsModel', () {
    test('convierte el contrato protegido v2', () {
      final result = StudentExamQuestionDescriptorsModel.fromJson(
        _validResponse(),
      );

      expect(result.examName, 'Evaluación parcial');

      expect(result.contractVersion, 2);

      expect(result.requiresOpeningQuestion, isTrue);

      expect(result.controlledPerQuestion, isTrue);

      expect(result.questions, hasLength(2));

      final first = result.questions.first;

      expect(first.id, 25);
      expect(first.sectionId, 3);
      expect(first.position, 1);

      expect(first.type, StudentQuestionType.open);

      expect(first.timeSeconds, 60);

      final second = result.questions.last;

      expect(second.id, 26);
      expect(second.sectionId, 3);
      expect(second.position, 2);

      expect(second.type, StudentQuestionType.multipleChoice);

      expect(second.timeSeconds, 45);

      expect(result.savedAnswers, {26: 'B'});
    });

    test('utiliza el orden de la lista como posición', () {
      final result = StudentExamQuestionDescriptorsModel.fromJson(
        _validResponse(),
      );

      expect(result.questions.map((question) => question.position), <int>[
        1,
        2,
      ]);
    });

    test('lee el control por pregunta desde data tiempo', () {
      final result = StudentExamQuestionDescriptorsModel.fromJson(
        _validResponse(controlledPerQuestion: 1),
      );

      expect(result.controlledPerQuestion, isTrue);
    });

    test('acepta el control temporal como texto', () {
      final result = StudentExamQuestionDescriptorsModel.fromJson(
        _validResponse(controlledPerQuestion: 'true'),
      );

      expect(result.controlledPerQuestion, isTrue);
    });

    test('permite respuestas guardadas vacías', () {
      final response = _validResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['respuestas'] = <String, String>{};

      final result = StudentExamQuestionDescriptorsModel.fromJson({
        'data': data,
      });

      expect(result.savedAnswers, isEmpty);
    });

    test('convierte las claves de respuestas a enteros', () {
      final response = _validResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['respuestas'] = {'25': 'Respuesta abierta', '26': 'B'};

      final result = StudentExamQuestionDescriptorsModel.fromJson({
        'data': data,
      });

      expect(result.savedAnswers[25], 'Respuesta abierta');

      expect(result.savedAnswers[26], 'B');
    });

    test('rechaza una respuesta sin estado temporal', () {
      final response = _validResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data.remove('tiempo');

      expect(
        () => StudentExamQuestionDescriptorsModel.fromJson({'data': data}),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('estado temporal'),
          ),
        ),
      );
    });

    test('rechaza una lista de preguntas ausente', () {
      final response = _validResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data.remove('preguntas');

      expect(
        () => StudentExamQuestionDescriptorsModel.fromJson({'data': data}),
        throwsFormatException,
      );
    });

    test('rechaza una pregunta sin identificador', () {
      final response = _validResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['preguntas'] = [
        {'apartado_id': 3, 'tipo': 'abierta', 'tiempo_segundos': 60},
      ];

      expect(
        () => StudentExamQuestionDescriptorsModel.fromJson({'data': data}),
        throwsFormatException,
      );
    });

    test('rechaza una versión de contrato inválida', () {
      final response = _validResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['version_contrato'] = 0;

      expect(
        () => StudentExamQuestionDescriptorsModel.fromJson({'data': data}),
        throwsFormatException,
      );
    });

    test('rechaza una respuesta guardada con clave inválida', () {
      final response = _validResponse();

      final data = Map<String, dynamic>.from(response['data']! as Map);

      data['respuestas'] = {'pregunta-invalida': 'Respuesta'};

      expect(
        () => StudentExamQuestionDescriptorsModel.fromJson({'data': data}),
        throwsFormatException,
      );
    });
  });
}

Map<String, dynamic> _validResponse({Object controlledPerQuestion = true}) {
  return {
    'data': {
      'nombre': 'Evaluación parcial',
      'version_contrato': 2,
      'requiere_abrir_pregunta': true,
      'respuestas': {'26': 'B'},
      'tiempo': {
        'intento_id': 17,
        'estado': 'en_progreso',
        'control_por_pregunta': controlledPerQuestion,
        'servidor_ahora': '2026-12-01T13:00:00-06:00',
        'fecha_limite': '2026-12-01T14:00:00-06:00',
        'examen_pregunta_id': null,
        'primer_acceso': null,
        'pregunta_fecha_limite': null,
        'puede_responder': false,
      },
      'preguntas': [
        {
          'examen_pregunta_id': 25,
          'apartado_id': 3,
          'tipo': 'abierta',
          'tiempo_segundos': 60,
        },
        {
          'examen_pregunta_id': 26,
          'apartado_id': 3,
          'tipo': 'opcion_multiple',
          'tiempo_segundos': 45,
        },
      ],
    },
  };
}
