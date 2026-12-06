import 'attempt_result.dart';

class ExamResults {
  const ExamResults({
    required this.examId,
    required this.examName,
    required this.scale,
    required this.attempts,
  });

  final int examId;
  final String examName;
  final String scale;
  final List<AttemptResult> attempts;

  String get maxScore {
    final partes = scale.split('-');
    return partes.length == 2 ? partes[1] : scale;
  }

  List<double> get _grades => [
    for (final intento in attempts)
      if (intento.grade != null) intento.grade!,
  ];

  int get totalAttempts => attempts.length;
  int get gradedAttempts => _grades.length;
  int get pendingAttempts => totalAttempts - gradedAttempts;

  int get awaitingGrading {
    return attempts
        .where((i) => i.status == 'finalizado' && i.grade == null)
        .length;
  }

  double? get average {
    final notas = _grades;
    if (notas.isEmpty) return null;
    return notas.reduce((a, b) => a + b) / notas.length;
  }

  double? get highest {
    final notas = _grades;
    if (notas.isEmpty) return null;
    return notas.reduce((a, b) => a > b ? a : b);
  }

  double? get lowest {
    final notas = _grades;
    if (notas.isEmpty) return null;
    return notas.reduce((a, b) => a < b ? a : b);
  }
}
