import 'student_matching_columns.dart';
import 'student_matching_pair.dart';
import 'student_question_option.dart';
import 'student_question_type.dart';

/// Pregunta perteneciente a un intento de examen.
class StudentExamQuestion {
  const StudentExamQuestion({
    required this.id,
    required this.sectionId,
    required this.type,
    required this.prompt,
    required this.timeSeconds,
    this.options = const [],
    this.matchingPairs = const [],
    this.matchingColumns,
  });

  /// Identificador `examen_pregunta_id`.
  final int id;

  /// Identificador del apartado.
  final int sectionId;

  /// Tipo de control que debe mostrarse.
  final StudentQuestionType type;

  /// Enunciado visible.
  final String prompt;

  /// Tiempo asignado por el backend.
  final int timeSeconds;

  /// Opciones para una pregunta de opción múltiple.
  final List<StudentQuestionOption> options;

  /// Compatibilidad con el contrato v1.
  final List<StudentMatchingPair> matchingPairs;

  /// Columnas independientes recibidas mediante v2.
  /// Las listas no deben emparejarse por índice.
  final StudentMatchingColumns? matchingColumns;

  bool get isOpen {
    return type == StudentQuestionType.open;
  }

  bool get isMultipleChoice {
    return type == StudentQuestionType.multipleChoice;
  }

  bool get isMatching {
    return type == StudentQuestionType.matching;
  }

  bool get isProgramming {
    return type == StudentQuestionType.programming;
  }

  int get timeMinutes {
    if (timeSeconds <= 0) {
      return 0;
    }

    return (timeSeconds / 60).ceil();
  }
}
