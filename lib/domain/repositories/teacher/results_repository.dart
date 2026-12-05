import '../../entities/teacher/exam_results.dart';

abstract interface class ResultsRepository {
  Future<ExamResults> getExamResults(int examId);
}
