class StudentQuestionTime {
  const StudentQuestionTime({
    required this.attemptId,
    required this.attemptStatus,
    required this.controlledPerQuestion,
    required this.serverNow,
    required this.attemptDeadline,
    required this.canAnswer,
    this.questionId,
    this.firstAccessAt,
    this.questionDeadline,
  });

  final int attemptId;
  final String attemptStatus;
  final bool controlledPerQuestion;

  final DateTime serverNow;
  final DateTime attemptDeadline;

  final int? questionId;
  final DateTime? firstAccessAt;
  final DateTime? questionDeadline;

  final bool canAnswer;

  /// En un intento controlado por pregunta, no se permite utilizar el
  /// límite global como sustituto de una pregunta que aún no fue abierta.
  DateTime? get effectiveDeadline {
    if (controlledPerQuestion) {
      final questionLimit = questionDeadline;

      if (questionId == null ||
          firstAccessAt == null ||
          questionLimit == null) {
        return null;
      }

      return attemptDeadline.isBefore(questionLimit)
          ? attemptDeadline
          : questionLimit;
    }

    return attemptDeadline;
  }

  bool get isAttemptOpen {
    return attemptStatus == 'en_progreso';
  }

  bool get hasOpenedQuestion {
    return questionId != null &&
        firstAccessAt != null &&
        questionDeadline != null;
  }
}
