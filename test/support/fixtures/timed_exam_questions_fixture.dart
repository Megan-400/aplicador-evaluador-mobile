import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_exam_question_descriptors.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_opened_question.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_descriptor.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_time.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_opened_question_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_question_descriptors_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_question_time_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/load_student_question_descriptors.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/open_student_question.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/synchronize_student_question_time.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/questions/timed_exam_questions_controller.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/elapsed_time_source.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/student_question_timer_controller.dart';

class TestTimedExamDependencies {
  const TestTimedExamDependencies({
    required this.questionsController,
    required this.timerController,
  });

  final TimedExamQuestionsController questionsController;

  final StudentQuestionTimerController timerController;

  void dispose() {
    questionsController.dispose();
    timerController.dispose();
  }
}

/// Construye un controlador v2 vacío para pruebas que no abren exámenes.
///
/// Por ejemplo:
///
/// - navegación del shell;
/// - cambio de tema;
/// - cierre de sesión;
/// - destinos de navegación.
TestTimedExamDependencies buildTestTimedExamDependencies() {
  final timerController = StudentQuestionTimerController(
    synchronizeTime: SynchronizeStudentQuestionTime(
      repository: _EmptyQuestionTimeRepository(),
    ),
    elapsedTimeSource: _StoppedElapsedTimeSource(),
    startTickerAutomatically: false,
  );

  final questionsController = TimedExamQuestionsController(
    loadDescriptors: LoadStudentQuestionDescriptors(
      repository: _EmptyDescriptorsRepository(),
    ),
    openQuestion: OpenStudentQuestion(
      repository: _UnusedOpenedQuestionRepository(),
    ),
    timerController: timerController,
  );

  return TestTimedExamDependencies(
    questionsController: questionsController,
    timerController: timerController,
  );
}

class _EmptyDescriptorsRepository
    implements StudentQuestionDescriptorsRepository {
  @override
  Future<StudentExamQuestionDescriptors> load({
    required String sessionToken,
  }) async {
    return const StudentExamQuestionDescriptors(
      examName: 'Examen de prueba',
      controlledPerQuestion: true,
      requiresOpeningQuestion: true,
      contractVersion: 2,
      questions: <StudentQuestionDescriptor>[],
      savedAnswers: <int, String>{},
    );
  }
}

class _UnusedOpenedQuestionRepository
    implements StudentOpenedQuestionRepository {
  @override
  Future<StudentOpenedQuestion> open({
    required String sessionToken,
    required int questionId,
  }) {
    throw StateError(
      'No debería abrir preguntas '
      'en este fixture vacío.',
    );
  }
}

class _EmptyQuestionTimeRepository implements StudentQuestionTimeRepository {
  @override
  Future<StudentQuestionTime> synchronize({
    required String sessionToken,
  }) async {
    final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

    return StudentQuestionTime(
      attemptId: 17,
      attemptStatus: 'en_progreso',
      controlledPerQuestion: true,
      serverNow: serverNow,
      attemptDeadline: serverNow.add(const Duration(minutes: 10)),
      canAnswer: false,
    );
  }
}

class _StoppedElapsedTimeSource implements ElapsedTimeSource {
  Duration _elapsed = Duration.zero;

  @override
  Duration get elapsed => _elapsed;

  @override
  void start() {}

  @override
  void stop() {}

  @override
  void reset() {
    _elapsed = Duration.zero;
  }
}
