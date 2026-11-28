import '../../domain/entities/student_exam_summary.dart';

/// Selecciones derivadas de la lista de exámenes.
/// El estado proporcionado por el backend es la fuente de verdad.
/// Las fechas se usan únicamente para ordenar y presentar.
abstract final class StudentExamSelectors {
  static List<StudentExamSummary> upcoming(
    Iterable<StudentExamSummary> exams, {
    int? limit,
  }) {
    final result = exams
        .where((exam) => exam.status == StudentExamStatus.upcoming)
        .toList(growable: true);

    result.sort(_compareOpeningDates);

    if (limit == null || limit >= result.length) {
      return List<StudentExamSummary>.unmodifiable(result);
    }

    return List<StudentExamSummary>.unmodifiable(result.take(limit));
  }

  static int _compareOpeningDates(
    StudentExamSummary first,
    StudentExamSummary second,
  ) {
    final firstDate = first.availableAt;
    final secondDate = second.availableAt;

    if (firstDate == null && secondDate == null) {
      return first.id.compareTo(second.id);
    }

    if (firstDate == null) {
      return 1;
    }

    if (secondDate == null) {
      return -1;
    }

    final dateComparison = firstDate.compareTo(secondDate);

    if (dateComparison != 0) {
      return dateComparison;
    }

    return first.id.compareTo(second.id);
  }
}
