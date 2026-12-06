import '../../../domain/entities/teacher/exam.dart';
import '../../../domain/repositories/teacher/exams_repository.dart';
import '../../datasources/remote/teacher/exams_remote_data_source.dart';

class ExamsRepositoryImpl implements ExamsRepository {
  ExamsRepositoryImpl({
    ExamsRemoteDataSource? remoteDataSource,
    this.accessTokenProvider,
  }) : _remote = remoteDataSource ?? ExamsRemoteDataSource();

  final ExamsRemoteDataSource _remote;
  final Future<String?> Function()? accessTokenProvider;

  @override
  Future<List<Exam>> getExams({int? groupId}) async {
    final token = await accessTokenProvider?.call();
    final exams = await _remote.fetchExams(
      groupId: groupId,
      accessToken: token,
    );
    return exams;
  }
}
