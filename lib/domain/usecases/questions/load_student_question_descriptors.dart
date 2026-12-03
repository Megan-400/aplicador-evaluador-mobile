import '../../entities/questions/student_exam_question_descriptors.dart';
import '../../repositories/questions/student_question_descriptors_repository.dart';

class LoadStudentQuestionDescriptors {
  const LoadStudentQuestionDescriptors({required this.repository});

  final StudentQuestionDescriptorsRepository repository;

  Future<StudentExamQuestionDescriptors> call({required String sessionToken}) {
    final token = sessionToken.trim();

    if (token.isEmpty) {
      throw const FormatException('La sesión del intento no está disponible.');
    }

    return repository.load(sessionToken: token);
  }
}
