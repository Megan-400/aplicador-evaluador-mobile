import 'dart:async';

import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_exam_question.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_exam_question_descriptors.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_opened_question.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_descriptor.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_time.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_type.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_opened_question_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_question_descriptors_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_question_time_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/load_student_question_descriptors.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/open_student_question.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/synchronize_student_question_time.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/questions/timed_exam_questions_controller.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/elapsed_time_source.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/student_question_timer_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TimedExamQuestionsController', () {
    test('carga descriptores y abre únicamente la primera pregunta', () async {
      final descriptorsRepository = _DescriptorsRepository();

      final openedRepository = _OpenedQuestionRepository();

      final dependencies = _buildDependencies(
        descriptorsRepository: descriptorsRepository,
        openedRepository: openedRepository,
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      final result = await controller.load(sessionToken: 'token-sintetico');

      expect(result, isTrue);

      expect(controller.status, TimedExamQuestionsStatus.ready);

      expect(controller.totalQuestions, 2);
      expect(controller.currentIndex, 0);
      expect(controller.currentQuestion?.id, 25);
      expect(controller.canAnswer, isTrue);

      expect(descriptorsRepository.callCount, 1);

      expect(openedRepository.openedIds, <int>[25]);

      expect(controller.openedQuestions.keys, <int>[25]);

      expect(controller.timerController.questionId, 25);

      expect(controller.timerController.remainingSeconds, 60);
    });

    test('expone los metadatos del contrato v2', () async {
      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _OpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      final collection = controller.descriptorCollection;

      expect(collection, isNotNull);
      expect(collection?.examName, 'Evaluación parcial');
      expect(collection?.contractVersion, 2);
      expect(collection?.requiresOpeningQuestion, isTrue);
      expect(collection?.controlledPerQuestion, isTrue);
    });

    test('avanza y abre la siguiente pregunta', () async {
      final openedRepository = _OpenedQuestionRepository();

      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: openedRepository,
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      final result = await controller.advance();

      expect(result, isTrue);
      expect(controller.currentIndex, 1);
      expect(controller.currentQuestion?.id, 26);

      expect(openedRepository.openedIds, <int>[25, 26]);

      expect(controller.timerController.questionId, 26);

      expect(controller.timerController.isTrackingQuestion(26), isTrue);
    });

    test('la última pregunta avanza a revisión', () async {
      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _OpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      await controller.advance();

      final result = await controller.advance();

      expect(result, isTrue);

      expect(controller.status, TimedExamQuestionsStatus.review);

      expect(controller.isReview, isTrue);

      expect(
        controller.timerController.status,
        StudentQuestionTimerStatus.initial,
      );
    });

    test('regresa a una pregunta abierta y '
        'recupera su plazo del servidor', () async {
      final openedRepository = _OpenedQuestionRepository();

      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: openedRepository,
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      await controller.advance();

      expect(openedRepository.openedIds, <int>[25, 26]);

      final result = await controller.goBack();

      expect(result, isTrue);
      expect(controller.currentIndex, 0);
      expect(controller.currentQuestion?.id, 25);

      // El contenido ya estaba abierto, pero open-question
      // se consulta nuevamente para recuperar el plazo
      // autoritativo sin reiniciarlo.
      expect(openedRepository.openedIds, <int>[25, 26, 25]);

      expect(controller.timerController.questionId, 25);

      expect(controller.timerController.isTrackingQuestion(25), isTrue);

      expect(controller.timerController.remainingSeconds, 60);
    });

    test('procesa el vencimiento una sola vez', () async {
      final elapsed = _FakeElapsedTimeSource();

      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _OpenedQuestionRepository(),
        elapsed: elapsed,
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 60));

      controller.timerController.refresh();

      expect(controller.consumeExpiration(), isTrue);

      expect(controller.isExpired, isTrue);

      expect(controller.consumeExpiration(), isFalse);
    });

    test('avanza después del vencimiento', () async {
      final elapsed = _FakeElapsedTimeSource();

      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _OpenedQuestionRepository(),
        elapsed: elapsed,
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 60));

      controller.timerController.refresh();
      controller.consumeExpiration();

      final result = await controller.advanceAfterExpiration();

      expect(result, isTrue);
      expect(controller.currentIndex, 1);
      expect(controller.currentQuestion?.id, 26);

      expect(controller.timerController.questionId, 26);
    });

    test('la última pregunta vencida abre la revisión', () async {
      final elapsed = _FakeElapsedTimeSource();

      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _OpenedQuestionRepository(),
        elapsed: elapsed,
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      await controller.advance();

      elapsed.advance(const Duration(seconds: 60));

      controller.timerController.refresh();
      controller.consumeExpiration();

      final result = await controller.advanceAfterExpiration();

      expect(result, isTrue);
      expect(controller.isReview, isTrue);
    });

    test('un intento sin preguntas abre la revisión', () async {
      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(
          questions: const <StudentQuestionDescriptor>[],
        ),
        openedRepository: _OpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      final result = await controller.load(sessionToken: 'token-sintetico');

      expect(result, isTrue);
      expect(controller.isReview, isTrue);
      expect(controller.currentQuestion, isNull);
      expect(controller.totalQuestions, 0);
    });

    test('expone un error al abrir una pregunta distinta', () async {
      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _WrongOpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      final result = await controller.load(sessionToken: 'token-sintetico');

      expect(result, isFalse);

      expect(controller.status, TimedExamQuestionsStatus.failure);

      expect(controller.errorMessage, contains('no corresponde'));
    });

    test('evita cargas simultáneas', () async {
      final descriptorsRepository = _PendingDescriptorsRepository();

      final dependencies = _buildDependencies(
        descriptorsRepository: descriptorsRepository,
        openedRepository: _OpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      final firstLoad = controller.load(sessionToken: 'token-sintetico');

      final secondResult = await controller.load(sessionToken: 'otro-token');

      expect(secondResult, isFalse);

      expect(descriptorsRepository.callCount, 1);

      descriptorsRepository.complete(_descriptorCollection());

      expect(await firstLoad, isTrue);
    });

    test('reset limpia preguntas y temporizador', () async {
      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _OpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      controller.reset();

      expect(controller.status, TimedExamQuestionsStatus.initial);

      expect(controller.descriptors, isEmpty);
      expect(controller.currentQuestion, isNull);
      expect(controller.openedQuestions, isEmpty);
      expect(controller.savedAnswers, isEmpty);

      expect(
        controller.timerController.status,
        StudentQuestionTimerStatus.initial,
      );
    });

    test('expone las respuestas guardadas de questions v2', () async {
      final collection = _descriptorCollection(
        savedAnswers: const <int, String>{25: 'Respuesta anterior'},
      );

      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(collection: collection),
        openedRepository: _OpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      expect(controller.savedAnswers[25], 'Respuesta anterior');

      expect(controller.savedAnswers.containsKey(26), isFalse);
    });

    test('las respuestas guardadas son de solo lectura', () async {
      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(
          collection: _descriptorCollection(
            savedAnswers: const <int, String>{25: 'Respuesta anterior'},
          ),
        ),
        openedRepository: _OpenedQuestionRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      await controller.load(sessionToken: 'token-sintetico');

      expect(
        () => controller.savedAnswers[26] = 'Cambio no permitido',
        throwsUnsupportedError,
      );
    });

    test('resincroniza la pregunta activa '
        'mediante open-question', () async {
      final openedRepository = _OpenedQuestionRepository();

      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: openedRepository,
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      final loaded = await controller.load(sessionToken: 'token-sintetico');

      expect(loaded, isTrue);

      expect(openedRepository.openedIds, <int>[25]);

      final synchronized = await controller.resynchronizeCurrent();

      expect(synchronized, isTrue);

      // open-question se consulta nuevamente
      // con el mismo identificador.
      expect(openedRepository.openedIds, <int>[25, 25]);

      expect(controller.currentQuestion?.id, 25);

      expect(controller.timerController.questionId, 25);

      expect(controller.timerController.remainingSeconds, 60);
    });

    test('rechaza una resincronización con '
        'otra pregunta', () async {
      final dependencies = _buildDependencies(
        descriptorsRepository: _DescriptorsRepository(),
        openedRepository: _WrongResynchronizationRepository(),
      );

      addTearDown(dependencies.dispose);

      final controller = dependencies.questionsController;

      expect(await controller.load(sessionToken: 'token-sintetico'), isTrue);

      final result = await controller.resynchronizeCurrent();

      expect(result, isFalse);

      expect(controller.status, TimedExamQuestionsStatus.failure);

      expect(controller.errorMessage, contains('pregunta activa'));
    });
  });
}

_TimedControllerDependencies _buildDependencies({
  required StudentQuestionDescriptorsRepository descriptorsRepository,
  required StudentOpenedQuestionRepository openedRepository,
  ElapsedTimeSource? elapsed,
}) {
  final timerController = StudentQuestionTimerController(
    synchronizeTime: SynchronizeStudentQuestionTime(
      repository: _TimeRepository(),
    ),
    elapsedTimeSource: elapsed ?? _FakeElapsedTimeSource(),
    startTickerAutomatically: false,
  );

  final questionsController = TimedExamQuestionsController(
    loadDescriptors: LoadStudentQuestionDescriptors(
      repository: descriptorsRepository,
    ),
    openQuestion: OpenStudentQuestion(repository: openedRepository),
    timerController: timerController,
  );

  return _TimedControllerDependencies(
    questionsController: questionsController,
    timerController: timerController,
  );
}

class _TimedControllerDependencies {
  const _TimedControllerDependencies({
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

StudentExamQuestionDescriptors _descriptorCollection({
  List<StudentQuestionDescriptor>? questions,
  Map<int, String> savedAnswers = const <int, String>{},
}) {
  return StudentExamQuestionDescriptors(
    examName: 'Evaluación parcial',
    controlledPerQuestion: true,
    requiresOpeningQuestion: true,
    contractVersion: 2,
    questions:
        questions ??
        const <StudentQuestionDescriptor>[
          StudentQuestionDescriptor(
            id: 25,
            sectionId: 3,
            position: 1,
            type: StudentQuestionType.open,
            timeSeconds: 60,
            hasSavedAnswer: false,
          ),
          StudentQuestionDescriptor(
            id: 26,
            sectionId: 3,
            position: 2,
            type: StudentQuestionType.multipleChoice,
            timeSeconds: 60,
            hasSavedAnswer: false,
          ),
        ],
    savedAnswers: savedAnswers,
  );
}

StudentOpenedQuestion _openedQuestion(int questionId) {
  final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

  final type = questionId == 26
      ? StudentQuestionType.multipleChoice
      : StudentQuestionType.open;

  return StudentOpenedQuestion(
    question: StudentExamQuestion(
      id: questionId,
      sectionId: 3,
      type: type,
      prompt: 'Pregunta $questionId',
      timeSeconds: 60,
      options: const [],
      matchingPairs: const [],
    ),
    time: StudentQuestionTime(
      attemptId: 17,
      attemptStatus: 'en_progreso',
      controlledPerQuestion: true,
      serverNow: serverNow,
      attemptDeadline: serverNow.add(const Duration(minutes: 10)),
      questionId: questionId,
      firstAccessAt: serverNow,
      questionDeadline: serverNow.add(const Duration(minutes: 1)),
      canAnswer: true,
    ),
  );
}

class _DescriptorsRepository implements StudentQuestionDescriptorsRepository {
  _DescriptorsRepository({
    StudentExamQuestionDescriptors? collection,
    List<StudentQuestionDescriptor>? questions,
  }) : _collection = collection ?? _descriptorCollection(questions: questions);

  final StudentExamQuestionDescriptors _collection;

  int callCount = 0;

  @override
  Future<StudentExamQuestionDescriptors> load({
    required String sessionToken,
  }) async {
    callCount++;
    return _collection;
  }
}

class _PendingDescriptorsRepository
    implements StudentQuestionDescriptorsRepository {
  final Completer<StudentExamQuestionDescriptors> _completer =
      Completer<StudentExamQuestionDescriptors>();

  int callCount = 0;

  @override
  Future<StudentExamQuestionDescriptors> load({required String sessionToken}) {
    callCount++;
    return _completer.future;
  }

  void complete(StudentExamQuestionDescriptors value) {
    _completer.complete(value);
  }
}

class _OpenedQuestionRepository implements StudentOpenedQuestionRepository {
  final List<int> openedIds = <int>[];

  final Map<int, StudentOpenedQuestion> _openedById =
      <int, StudentOpenedQuestion>{};

  @override
  Future<StudentOpenedQuestion> open({
    required String sessionToken,
    required int questionId,
  }) async {
    openedIds.add(questionId);

    return _openedById.putIfAbsent(
      questionId,
      () => _openedQuestion(questionId),
    );
  }
}

class _WrongOpenedQuestionRepository
    implements StudentOpenedQuestionRepository {
  @override
  Future<StudentOpenedQuestion> open({
    required String sessionToken,
    required int questionId,
  }) async {
    return _openedQuestion(999);
  }
}

class _TimeRepository implements StudentQuestionTimeRepository {
  int activeQuestionId = 25;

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
      questionId: activeQuestionId,
      firstAccessAt: serverNow,
      questionDeadline: serverNow.add(const Duration(minutes: 1)),
      canAnswer: true,
    );
  }
}

class _FakeElapsedTimeSource implements ElapsedTimeSource {
  Duration _elapsed = Duration.zero;
  bool _running = false;

  @override
  Duration get elapsed => _elapsed;

  @override
  void start() {
    _running = true;
  }

  @override
  void stop() {
    _running = false;
  }

  @override
  void reset() {
    _elapsed = Duration.zero;
  }

  void advance(Duration duration) {
    if (_running) {
      _elapsed += duration;
    }
  }
}

class _WrongResynchronizationRepository
    implements StudentOpenedQuestionRepository {
  int callCount = 0;

  @override
  Future<StudentOpenedQuestion> open({
    required String sessionToken,
    required int questionId,
  }) async {
    callCount++;

    if (callCount == 1) {
      return _openedQuestion(questionId);
    }

    return _openedQuestion(999);
  }
}
