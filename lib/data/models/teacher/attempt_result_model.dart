import '../../../domain/entities/teacher/attempt_result.dart';

class AttemptResultModel extends AttemptResult {
  const AttemptResultModel({
    required super.attemptId,
    required super.studentId,
    required super.studentName,
    required super.status,
    required super.gradedQuestions,
    required super.totalQuestions,
    required super.grade,
    required super.isComplete,
  });

  factory AttemptResultModel.fromJson(Map<String, dynamic> json) {
    final completo = json['completo'];
    return AttemptResultModel(
      attemptId: (json['intento_id'] as num).toInt(),
      studentId: (json['alumno_id'] as num).toInt(),
      studentName: (json['nombre'] as String?) ?? '',
      status: (json['estado'] as String?) ?? '',
      gradedQuestions: (json['calificadas'] as num).toInt(),
      totalQuestions: (json['total_preguntas'] as num).toInt(),
      grade: _parseGrade(json['calificacion']),
      isComplete: completo == true || completo == 1,
    );
  }

  static double? _parseGrade(Object? value) {
    if (value == null) return null;
    final grade = switch (value) {
      num() => value.toDouble(),
      String() => double.tryParse(value.trim()),
      _ => null,
    };
    if (grade == null || !grade.isFinite) {
      throw const FormatException(
        'La calificación del intento no tiene un formato válido.',
      );
    }
    return grade;
  }
}
