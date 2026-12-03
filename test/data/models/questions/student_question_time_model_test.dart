import 'package:aplicador_evaluador_mobile/data/models/questions/student_question_time_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentQuestionTimeModel', () {
    test('convierte el estado temporal de una pregunta', () {
      final result = StudentQuestionTimeModel.fromJson({
        'intento_id': 17,
        'estado': 'en_progreso',
        'control_por_pregunta': true,
        'servidor_ahora': '2026-11-30T14:20:00-06:00',
        'fecha_limite': '2026-11-30T14:30:00-06:00',
        'examen_pregunta_id': 25,
        'primer_acceso': '2026-11-30T14:20:00-06:00',
        'pregunta_fecha_limite': '2026-11-30T14:21:00-06:00',
        'puede_responder': true,
      });

      expect(result.attemptId, 17);
      expect(result.attemptStatus, 'en_progreso');
      expect(result.controlledPerQuestion, isTrue);
      expect(result.questionId, 25);
      expect(result.canAnswer, isTrue);

      expect(
        result.effectiveDeadline,
        DateTime.parse('2026-11-30T14:21:00-06:00'),
      );
    });

    test('permite estado sin pregunta abierta', () {
      final result = StudentQuestionTimeModel.fromJson({
        'intento_id': 17,
        'estado': 'en_progreso',
        'control_por_pregunta': true,
        'servidor_ahora': '2026-11-30T14:20:00-06:00',
        'fecha_limite': '2026-11-30T14:30:00-06:00',
        'examen_pregunta_id': null,
        'primer_acceso': null,
        'pregunta_fecha_limite': null,
        'puede_responder': false,
      });

      expect(result.attemptId, 17);

      expect(result.controlledPerQuestion, isTrue);

      expect(result.questionId, isNull);
      expect(result.firstAccessAt, isNull);
      expect(result.questionDeadline, isNull);

      expect(result.hasOpenedQuestion, isFalse);

      // En un intento controlado por pregunta,
      // el límite global no sustituye al plazo
      // de una pregunta todavía no abierta.
      expect(result.effectiveDeadline, isNull);

      expect(
        result.attemptDeadline,
        DateTime.parse('2026-11-30T14:30:00-06:00'),
      );

      expect(result.canAnswer, isFalse);
    });

    test('utiliza el límite global si termina primero', () {
      final result = StudentQuestionTimeModel.fromJson({
        'intento_id': 17,
        'estado': 'en_progreso',
        'control_por_pregunta': true,
        'servidor_ahora': '2026-11-30T14:20:00-06:00',
        'fecha_limite': '2026-11-30T14:20:30-06:00',
        'examen_pregunta_id': 25,
        'primer_acceso': '2026-11-30T14:20:00-06:00',
        'pregunta_fecha_limite': '2026-11-30T14:21:00-06:00',
        'puede_responder': true,
      });

      expect(result.effectiveDeadline, result.attemptDeadline);
    });

    test('rechaza fechas inválidas', () {
      expect(
        () => StudentQuestionTimeModel.fromJson({
          'intento_id': 17,
          'estado': 'en_progreso',
          'control_por_pregunta': true,
          'servidor_ahora': 'sin-fecha',
          'fecha_limite': '2026-11-30T14:30:00-06:00',
          'puede_responder': true,
        }),
        throwsFormatException,
      );
    });

    test('rechaza control temporal con un valor ambiguo', () {
      expect(
        () => StudentQuestionTimeModel.fromJson({
          'intento_id': 17,
          'estado': 'en_progreso',
          'control_por_pregunta': 2,
          'servidor_ahora': '2026-11-30T14:20:00-06:00',
          'fecha_limite': '2026-11-30T14:30:00-06:00',
          'examen_pregunta_id': 25,
          'primer_acceso': '2026-11-30T14:20:00-06:00',
          'pregunta_fecha_limite': '2026-11-30T14:21:00-06:00',
          'puede_responder': true,
        }),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('control_por_pregunta'),
          ),
        ),
      );
    });

    test('rechaza control temporal con texto desconocido', () {
      expect(
        () => StudentQuestionTimeModel.fromJson({
          'intento_id': 17,
          'estado': 'en_progreso',
          'control_por_pregunta': 'desconocido',
          'servidor_ahora': '2026-11-30T14:20:00-06:00',
          'fecha_limite': '2026-11-30T14:30:00-06:00',
          'examen_pregunta_id': 25,
          'primer_acceso': '2026-11-30T14:20:00-06:00',
          'pregunta_fecha_limite': '2026-11-30T14:21:00-06:00',
          'puede_responder': true,
        }),
        throwsFormatException,
      );
    });

    test('convierte una respuesta envuelta en data', () {
      final result = StudentQuestionTimeModel.fromJson({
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
      });

      expect(result.attemptId, 17);
      expect(result.questionId, 25);
    });

    test('acepta indicadores booleanos como enteros', () {
      final result = StudentQuestionTimeModel.fromJson({
        'data': {
          'intento_id': 17,
          'estado': 'en_progreso',
          'control_por_pregunta': 1,
          'servidor_ahora': '2026-12-01T13:00:00-06:00',
          'fecha_limite': '2026-12-01T14:00:00-06:00',
          'examen_pregunta_id': 25,
          'primer_acceso': '2026-12-01T13:00:00-06:00',
          'pregunta_fecha_limite': '2026-12-01T13:01:00-06:00',
          'puede_responder': 1,
        },
      });

      expect(result.controlledPerQuestion, isTrue);

      expect(result.canAnswer, isTrue);
    });

    test('acepta indicadores booleanos como texto', () {
      final result = StudentQuestionTimeModel.fromJson({
        'data': {
          'intento_id': 17,
          'estado': 'en_progreso',
          'control_por_pregunta': 'true',
          'servidor_ahora': '2026-12-01T13:00:00-06:00',
          'fecha_limite': '2026-12-01T14:00:00-06:00',
          'examen_pregunta_id': 25,
          'primer_acceso': '2026-12-01T13:00:00-06:00',
          'pregunta_fecha_limite': '2026-12-01T13:01:00-06:00',
          'puede_responder': '1',
        },
      });

      expect(result.controlledPerQuestion, isTrue);

      expect(result.canAnswer, isTrue);
    });

    test('utiliza el límite global cuando no hay '
        'control por pregunta', () {
      final result = StudentQuestionTimeModel.fromJson({
        'intento_id': 17,
        'estado': 'en_progreso',
        'control_por_pregunta': false,
        'servidor_ahora': '2026-11-30T14:20:00-06:00',
        'fecha_limite': '2026-11-30T14:30:00-06:00',
        'examen_pregunta_id': null,
        'primer_acceso': null,
        'pregunta_fecha_limite': null,
        'puede_responder': true,
      });

      expect(result.hasOpenedQuestion, isFalse);

      expect(result.effectiveDeadline, result.attemptDeadline);

      expect(
        result.effectiveDeadline,
        DateTime.parse('2026-11-30T14:30:00-06:00'),
      );
    });
  });
}
