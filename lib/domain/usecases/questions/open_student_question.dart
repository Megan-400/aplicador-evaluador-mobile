import '../../entities/questions/student_opened_question.dart';
import '../../repositories/questions/student_opened_question_repository.dart';

class OpenStudentQuestion {
  const OpenStudentQuestion({required this.repository});

  final StudentOpenedQuestionRepository repository;

  Future<StudentOpenedQuestion> call({
    required String sessionToken,
    required int questionId,
  }) {
    final token = sessionToken.trim();

    if (token.isEmpty) {
      throw const FormatException('La sesión del intento no está disponible.');
    }

    if (questionId <= 0) {
      throw const FormatException('La pregunta no es válida.');
    }

    return repository.open(sessionToken: token, questionId: questionId);
  }
}
