import '../../../domain/entities/teacher/exam_results.dart';
import '../../../domain/repositories/teacher/results_repository.dart';
import '../../datasources/remote/teacher/results_remote_data_source.dart';

class ResultsRepositoryImpl implements ResultsRepository {
  ResultsRepositoryImpl({
    ResultsRemoteDataSource? remoteDataSource,
    this.accessTokenProvider,
  }) : _remote = remoteDataSource ?? ResultsRemoteDataSource();

  final ResultsRemoteDataSource _remote;
  final Future<String?> Function()? accessTokenProvider;

  @override
  Future<ExamResults> getExamResults(int examId) async {
    final token = await accessTokenProvider?.call();
    return _remote.fetchExamResults(examId: examId, accessToken: token);
  }
}
