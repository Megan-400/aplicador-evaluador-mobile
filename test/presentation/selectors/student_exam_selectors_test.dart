import 'package:aplicador_evaluador_mobile/domain/entities/student_exam_summary.dart';
import 'package:aplicador_evaluador_mobile/presentation/selectors/student_exam_selectors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  StudentExamSummary exam({
    required String id,
    required String title,
    required StudentExamStatus status,
    DateTime? availableAt,
  }) {
    return StudentExamSummary(
      id: id,
      title: title,
      subject: 'Matemáticas',
      status: status,
      durationMinutes: 45,
      questionCount: 20,
      availableAt: availableAt,
      dueAt: availableAt?.add(const Duration(hours: 2)),
    );
  }

  group('StudentExamSelectors.upcoming', () {
    test('incluye únicamente exámenes próximos', () {
      final exams = [
        exam(id: '1', title: 'Disponible', status: StudentExamStatus.available),
        exam(id: '2', title: 'Próximo', status: StudentExamStatus.upcoming),
        exam(id: '3', title: 'Completado', status: StudentExamStatus.completed),
        exam(id: '4', title: 'Cerrado', status: StudentExamStatus.closed),
      ];

      final result = StudentExamSelectors.upcoming(exams);

      expect(result, hasLength(1));
      expect(result.single.id, '2');
    });

    test('ordena por fecha de apertura ascendente', () {
      final exams = [
        exam(
          id: '3',
          title: 'Tercero',
          status: StudentExamStatus.upcoming,
          availableAt: DateTime.utc(2026, 12, 10, 15),
        ),
        exam(
          id: '1',
          title: 'Primero',
          status: StudentExamStatus.upcoming,
          availableAt: DateTime.utc(2026, 12, 2, 9),
        ),
        exam(
          id: '2',
          title: 'Segundo',
          status: StudentExamStatus.upcoming,
          availableAt: DateTime.utc(2026, 12, 5, 11),
        ),
      ];

      final result = StudentExamSelectors.upcoming(exams);

      expect(result.map((item) => item.id), ['1', '2', '3']);
    });

    test('coloca fechas nulas al final', () {
      final exams = [
        exam(id: '2', title: 'Sin fecha', status: StudentExamStatus.upcoming),
        exam(
          id: '1',
          title: 'Con fecha',
          status: StudentExamStatus.upcoming,
          availableAt: DateTime.utc(2026, 12, 2),
        ),
      ];

      final result = StudentExamSelectors.upcoming(exams);

      expect(result.map((item) => item.id), ['1', '2']);
    });

    test('desempata fechas iguales por identificador', () {
      final date = DateTime.utc(2026, 12, 2);

      final exams = [
        exam(
          id: '20',
          title: 'Segundo',
          status: StudentExamStatus.upcoming,
          availableAt: date,
        ),
        exam(
          id: '10',
          title: 'Primero',
          status: StudentExamStatus.upcoming,
          availableAt: date,
        ),
      ];

      final result = StudentExamSelectors.upcoming(exams);

      expect(result.map((item) => item.id), ['10', '20']);
    });

    test('limita el resultado', () {
      final exams = List.generate(5, (index) {
        return exam(
          id: '${index + 1}',
          title: 'Examen ${index + 1}',
          status: StudentExamStatus.upcoming,
          availableAt: DateTime.utc(2026, 12, index + 1),
        );
      });

      final result = StudentExamSelectors.upcoming(exams, limit: 3);

      expect(result, hasLength(3));

      expect(result.map((item) => item.id), ['1', '2', '3']);
    });

    test('no modifica la lista original', () {
      final exams = [
        exam(
          id: '2',
          title: 'Segundo',
          status: StudentExamStatus.upcoming,
          availableAt: DateTime.utc(2026, 12, 2),
        ),
        exam(
          id: '1',
          title: 'Primero',
          status: StudentExamStatus.upcoming,
          availableAt: DateTime.utc(2026, 12, 1),
        ),
      ];

      StudentExamSelectors.upcoming(exams);

      expect(exams.map((item) => item.id), ['2', '1']);
    });

    test('devuelve una lista no modificable', () {
      final result = StudentExamSelectors.upcoming([
        exam(id: '1', title: 'Próximo', status: StudentExamStatus.upcoming),
      ]);

      expect(
        () => result.add(
          exam(id: '2', title: 'Otro', status: StudentExamStatus.upcoming),
        ),
        throwsUnsupportedError,
      );
    });
  });
}
