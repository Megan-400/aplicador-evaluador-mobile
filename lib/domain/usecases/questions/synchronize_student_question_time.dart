import '../../entities/questions/student_question_time.dart';
import '../../repositories/questions/student_question_time_repository.dart';

class SynchronizeStudentQuestionTime {
  const SynchronizeStudentQuestionTime({required this.repository});

  final StudentQuestionTimeRepository repository;

  Future<StudentQuestionTime> call({required String sessionToken}) {
    final normalizedToken = sessionToken.trim();

    if (normalizedToken.isEmpty) {
      throw const FormatException('La sesión del intento no está disponible.');
    }

    return repository.synchronize(sessionToken: normalizedToken);
  }
}
