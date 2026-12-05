import '../../entities/teacher/group.dart';

abstract interface class GroupsRepository {
  Future<List<Group>> getGroups();
}
