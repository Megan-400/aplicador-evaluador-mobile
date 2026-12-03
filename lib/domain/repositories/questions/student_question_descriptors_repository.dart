import '../../entities/questions/student_exam_question_descriptors.dart';

abstract interface class StudentQuestionDescriptorsRepository {
  Future<StudentExamQuestionDescriptors> load({required String sessionToken});
}
