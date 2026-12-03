import '../../../domain/entities/questions/student_opened_question.dart';
import '../../../domain/repositories/questions/student_opened_question_repository.dart';
import '../../datasources/remote/questions/student_opened_question_remote_data_source.dart';

class StudentOpenedQuestionRepositoryImpl
    implements StudentOpenedQuestionRepository {
  const StudentOpenedQuestionRepositoryImpl({required this.remoteDataSource});

  final StudentOpenedQuestionRemoteDataSource remoteDataSource;

  @override
  Future<StudentOpenedQuestion> open({
    required String sessionToken,
    required int questionId,
  }) {
    return remoteDataSource.open(
      sessionToken: sessionToken,
      questionId: questionId,
    );
  }
}
