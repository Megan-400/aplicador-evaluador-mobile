import '../../entities/questions/student_question_time.dart';

abstract interface class StudentQuestionTimeRepository {
  Future<StudentQuestionTime> synchronize({required String sessionToken});
}
