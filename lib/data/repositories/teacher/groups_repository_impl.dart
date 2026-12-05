import '../../../domain/entities/teacher/group.dart';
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
    final groups = await _remote.fetchGroups(accessToken: token);
    return groups;
  }
}
