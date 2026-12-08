/// Clasificación visible del resultado de una evaluación.
enum StudentGradeResult { passed, notPassed, provisional, pending, hidden }

/// Información resumida de una calificación publicada.
class StudentGradeSummary {
  const StudentGradeSummary({
    required this.id,
    this.examId,
    required this.examTitle,
    required this.subject,
    required this.score,
    required this.maximumScore,
    required this.result,
    required this.publishedAt,
  });

  /// Identificador del intento entregado.
  final String id;

  /// Las respuestas antiguas del panel pueden omitir el identificador de examen.
  final String? examId;
  final String examTitle;
  final String subject;
  final double? score;
  final double maximumScore;
  final StudentGradeResult result;
  final DateTime publishedAt;

  /// Porcentaje obtenido respecto a la puntuación máxima.
  double? get percentage {
    final value = score;
    if (value == null || maximumScore <= 0) return null;
    return (value / maximumScore) * 100;
  }
}
