import '../../../domain/entities/teacher/group.dart';
import '../../../domain/entities/teacher/student.dart';
import '../../../domain/repositories/teacher/groups_repository.dart';
import '../../datasources/remote/teacher/groups_remote_data_source.dart';

class GroupsRepositoryImpl implements GroupsRepository {
  GroupsRepositoryImpl({
    GroupsRemoteDataSource? remoteDataSource,
    this.accessTokenProvider,
  }) : _remote = remoteDataSource ?? GroupsRemoteDataSource();

  final GroupsRemoteDataSource _remote;
  final Future<String?> Function()? accessTokenProvider;

  @override
  Future<List<Group>> getGroups() async {
    final token = await accessTokenProvider?.call();
    return _remote.fetchGroups(accessToken: token);
  }

  @override
  Future<Group> updateEndDate(int groupId, DateTime? endDate) async {
    final token = await accessTokenProvider?.call();
    return _remote.updateEndDate(
      groupId: groupId,
      endDate: endDate,
      accessToken: token,
    );
  }

  @override
  Future<List<Student>> getStudents(int groupId) async {
    final token = await accessTokenProvider?.call();
    return _remote.fetchStudents(groupId: groupId, accessToken: token);
  }
}
