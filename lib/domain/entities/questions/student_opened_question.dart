import 'student_exam_question.dart';
import 'student_question_time.dart';

class StudentOpenedQuestion {
  const StudentOpenedQuestion({
    required this.question,
    required this.time,
    this.savedAnswer,
  });

  final StudentExamQuestion question;
  final StudentQuestionTime time;

  /// Última respuesta confirmada por el backend, si existe.
  final String? savedAnswer;

  bool get canAnswer {
    return time.canAnswer && time.questionId == question.id;
  }
}
