import 'student_question_type.dart';

/// Metadatos de una pregunta sin exponer todavía su contenido.
class StudentQuestionDescriptor {
  const StudentQuestionDescriptor({
    required this.id,
    required this.sectionId,
    required this.position,
    required this.type,
    required this.timeSeconds,
    required this.hasSavedAnswer,
  });

  final int id;
  final int sectionId;
  final int position;
  final StudentQuestionType type;
  final int timeSeconds;
  final bool hasSavedAnswer;
}
