import '../../entities/teacher/exam.dart';

abstract interface class ExamsRepository {
  Future<List<Exam>> getExams({int? groupId});
}
