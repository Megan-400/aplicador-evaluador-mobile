import '../../entities/teacher/group.dart';
import '../../entities/teacher/student.dart';

abstract interface class GroupsRepository {
  Future<List<Group>> getGroups();

  Future<List<Student>> getStudents(int groupId);
}
