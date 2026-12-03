import '../../entities/questions/student_opened_question.dart';

abstract interface class StudentOpenedQuestionRepository {
  Future<StudentOpenedQuestion> open({
    required String sessionToken,
    required int questionId,
  });
}
