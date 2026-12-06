import 'package:aplicador_evaluador_mobile/domain/entities/teacher/attempt_result.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam_results.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExamResults', () {
    test('maxScore extrae el máximo de la escala', () {
      const r = ExamResults(
        examId: 1,
        examName: 'X',
        scale: '0-10',
        attempts: [],
      );
      expect(r.maxScore, '10');
    });

    test('calcula awaitingGrading solo de finalizados sin nota', () {
      const r = ExamResults(
        examId: 1,
        examName: 'X',
        scale: '0-10',
        attempts: [
          AttemptResult(
            attemptId: 1,
            studentId: 1,
            studentName: 'A',
            status: 'finalizado',
            gradedQuestions: 5,
            totalQuestions: 5,
            grade: 8.0,
            isComplete: true,
          ),
          AttemptResult(
            attemptId: 2,
            studentId: 2,
            studentName: 'B',
            status: 'finalizado',
            gradedQuestions: 3,
            totalQuestions: 5,
            grade: null,
            isComplete: false,
          ),
          AttemptResult(
            attemptId: 3,
            studentId: 3,
            studentName: 'C',
            status: 'en_progreso',
            gradedQuestions: 0,
            totalQuestions: 5,
            grade: null,
            isComplete: false,
          ),
        ],
      );

      expect(r.awaitingGrading, 1);
      expect(r.totalAttempts, 3);
      expect(r.gradedAttempts, 1);
    });

    test('average, highest, lowest funcionan con notas', () {
      const r = ExamResults(
        examId: 1,
        examName: 'X',
        scale: '0-10',
        attempts: [
          AttemptResult(
            attemptId: 1,
            studentId: 1,
            studentName: 'A',
            status: 'finalizado',
            gradedQuestions: 5,
            totalQuestions: 5,
            grade: 8.0,
            isComplete: true,
          ),
          AttemptResult(
            attemptId: 2,
            studentId: 2,
            studentName: 'B',
            status: 'finalizado',
            gradedQuestions: 5,
            totalQuestions: 5,
            grade: 6.0,
            isComplete: true,
          ),
        ],
      );

      expect(r.average, 7.0);
      expect(r.highest, 8.0);
      expect(r.lowest, 6.0);
    });
  });
}
