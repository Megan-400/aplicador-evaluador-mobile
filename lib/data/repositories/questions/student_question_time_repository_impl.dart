import '../../../domain/entities/questions/student_question_time.dart';
import '../../../domain/repositories/questions/student_question_time_repository.dart';
import '../../datasources/remote/questions/student_question_time_remote_data_source.dart';

class StudentQuestionTimeRepositoryImpl
    implements StudentQuestionTimeRepository {
  const StudentQuestionTimeRepositoryImpl({required this.remoteDataSource});

  final StudentQuestionTimeRemoteDataSource remoteDataSource;

  @override
  Future<StudentQuestionTime> synchronize({required String sessionToken}) {
    return remoteDataSource.synchronize(sessionToken: sessionToken);
  }
}
