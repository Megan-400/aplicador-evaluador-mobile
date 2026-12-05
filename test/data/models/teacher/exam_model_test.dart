import 'package:aplicador_evaluador_mobile/data/models/teacher/exam_model.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExamModel', () {
    test('parsea un examen publicado en el futuro', () {
      final now = DateTime.now();
      final model = ExamModel.fromJson({
        'id': 16,
        'grupo_id': 5,
        'nombre': 'POO EXAM 2',
        'fecha_apertura': now.toIso8601String(),
        'fecha_cierre': now.add(const Duration(hours: 2)).toIso8601String(),
        'orden': 'aleatorio',
        'escala': '0-10',
        'plataforma_permitida': 'ambas',
        'publicado': true,
        'resultado_visible': 'final',
      });

      expect(model.id, 16);
      expect(model.groupId, 5);
      expect(model.name, 'POO EXAM 2');
      expect(model.isPublished, isTrue);
      expect(model.status, ExamStatus.published);
    });

    test('detecta examen cerrado por fecha', () {
      final now = DateTime.now();
      final model = ExamModel.fromJson({
        'id': 1,
        'grupo_id': 1,
        'nombre': 'X',
        'fecha_apertura': now
            .subtract(const Duration(days: 2))
            .toIso8601String(),
        'fecha_cierre': now.subtract(const Duration(days: 1)).toIso8601String(),
        'orden': 'fijo',
        'escala': '0-100',
        'plataforma_permitida': 'web',
        'publicado': true,
        'resultado_visible': 'final',
      });

      expect(model.status, ExamStatus.closed);
    });

    test('detecta borrador cuando no está publicado', () {
      final model = ExamModel.fromJson({
        'id': 1,
        'grupo_id': 1,
        'nombre': 'X',
        'publicado': false,
        'orden': 'fijo',
        'escala': '0-100',
        'plataforma_permitida': 'web',
        'resultado_visible': 'final',
      });

      expect(model.status, ExamStatus.draft);
    });
  });
}
