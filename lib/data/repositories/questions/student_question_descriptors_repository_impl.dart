import '../../../domain/entities/questions/student_exam_question_descriptors.dart';
import '../../../domain/repositories/questions/student_question_descriptors_repository.dart';
import '../../datasources/remote/questions/student_question_descriptors_remote_data_source.dart';

class StudentQuestionDescriptorsRepositoryImpl
    implements StudentQuestionDescriptorsRepository {
  const StudentQuestionDescriptorsRepositoryImpl({
    required this.remoteDataSource,
  });

  final StudentQuestionDescriptorsRemoteDataSource remoteDataSource;

  @override
  Future<StudentExamQuestionDescriptors> load({required String sessionToken}) {
    return remoteDataSource.load(sessionToken: sessionToken);
  }
}
