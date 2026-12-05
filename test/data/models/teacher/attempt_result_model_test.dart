import 'package:aplicador_evaluador_mobile/data/models/teacher/attempt_result_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parsea un intento calificado', () {
    final m = AttemptResultModel.fromJson({
      'intento_id': 5,
      'alumno_id': 23,
      'nombre': 'Luz Elena',
      'estado': 'finalizado',
      'calificadas': 5,
      'total_preguntas': 5,
      'calificacion': 8.5,
      'completo': true,
    });
    expect(m.attemptId, 5);
    expect(m.grade, 8.5);
    expect(m.isComplete, isTrue);
  });

  test('parsea un intento pendiente', () {
    final m = AttemptResultModel.fromJson({
      'intento_id': 6,
      'alumno_id': 24,
      'nombre': 'Alumno',
      'estado': 'finalizado',
      'calificadas': 3,
      'total_preguntas': 5,
      'calificacion': null,
      'completo': false,
    });
    expect(m.grade, isNull);
    expect(m.isComplete, isFalse);
  });
}
