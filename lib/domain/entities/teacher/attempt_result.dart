class AttemptResult {
  const AttemptResult({
    required this.attemptId,
    required this.studentId,
    required this.studentName,
    required this.status,
    required this.gradedQuestions,
    required this.totalQuestions,
    required this.grade,
    required this.isComplete,
  });

  final int attemptId;
  final int studentId;
  final String studentName;
  final String status;
  final int gradedQuestions;
  final int totalQuestions;
  final double? grade;
  final bool isComplete;
}
