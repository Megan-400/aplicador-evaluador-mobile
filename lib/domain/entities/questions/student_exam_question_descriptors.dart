import 'student_question_descriptor.dart';

class StudentExamQuestionDescriptors {
  const StudentExamQuestionDescriptors({
    required this.examName,
    required this.controlledPerQuestion,
    required this.requiresOpeningQuestion,
    required this.contractVersion,
    required this.questions,
    required this.savedAnswers,
  });

  final String examName;
  final bool controlledPerQuestion;
  final bool requiresOpeningQuestion;
  final int contractVersion;

  final List<StudentQuestionDescriptor> questions;

  final Map<int, String> savedAnswers;
}
