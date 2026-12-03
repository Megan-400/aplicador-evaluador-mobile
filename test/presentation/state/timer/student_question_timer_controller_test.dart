import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_time.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_question_time_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/synchronize_student_question_time.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/elapsed_time_source.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/student_question_timer_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentQuestionTimerController', () {
    test('inicia sin tiempo activo', () {
      final controller = _buildController(repository: _SuccessTimeRepository());

      addTearDown(controller.dispose);

      expect(controller.status, StudentQuestionTimerStatus.initial);
      expect(controller.remaining, Duration.zero);
      expect(controller.formattedRemaining, '00:00');
      expect(controller.canAnswer, isFalse);
      expect(controller.isExpired, isFalse);
    });

    test('sincroniza y utiliza el límite de la pregunta', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      final result = await controller.synchronize(
        sessionToken: 'token-sintetico',
      );

      expect(result, isTrue);
      expect(controller.status, StudentQuestionTimerStatus.running);
      expect(controller.questionId, 25);
      expect(controller.remainingSeconds, 60);
      expect(controller.formattedRemaining, '01:00');
      expect(controller.canAnswer, isTrue);
    });

    test('calcula el tiempo desde una fuente monotónica', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 15));

      controller.refresh();

      expect(controller.remainingSeconds, 45);
      expect(controller.formattedRemaining, '00:45');
    });

    test('no acumula deriva entre actualizaciones', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 20));

      controller.refresh();
      controller.refresh();
      controller.refresh();

      expect(controller.remainingSeconds, 40);
    });

    test('marca advertencia en los últimos 30 segundos', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 31));

      controller.refresh();

      expect(controller.remainingSeconds, 29);
      expect(controller.isWarning, isTrue);
      expect(controller.isCritical, isFalse);
    });

    test('marca estado crítico en los últimos 10 segundos', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 51));

      controller.refresh();

      expect(controller.remainingSeconds, 9);
      expect(controller.isWarning, isFalse);
      expect(controller.isCritical, isTrue);
    });

    test('vence al alcanzar la fecha límite', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 60));

      controller.refresh();

      expect(controller.status, StudentQuestionTimerStatus.expired);
      expect(controller.remainingSeconds, 0);
      expect(controller.formattedRemaining, '00:00');
      expect(controller.canAnswer, isFalse);
      expect(elapsed.isRunning, isFalse);
    });

    test('consume el vencimiento una sola vez', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      elapsed.advance(const Duration(seconds: 60));

      controller.refresh();

      expect(controller.takeExpirationNotification(), isTrue);
      expect(controller.takeExpirationNotification(), isFalse);
    });

    test('vence inmediatamente si el servidor '
        'indica que no puede responder', () async {
      final controller = _buildController(
        repository: _SuccessTimeRepository(canAnswer: false),
      );

      addTearDown(controller.dispose);

      final result = await controller.synchronize(
        sessionToken: 'token-sintetico',
      );

      expect(result, isTrue);
      expect(controller.status, StudentQuestionTimerStatus.expired);
      expect(controller.canAnswer, isFalse);
      expect(controller.remainingSeconds, 0);
    });

    test('utiliza el límite global si termina '
        'antes que el plazo de la pregunta', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(
          attemptDuration: const Duration(seconds: 30),
          questionDuration: const Duration(seconds: 60),
        ),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      expect(controller.remainingSeconds, 30);

      elapsed.advance(const Duration(seconds: 30));

      controller.refresh();

      expect(controller.isExpired, isTrue);
    });

    test('utiliza el límite global en un intento '
        'sin control por pregunta', () {
      final controller = _buildController(repository: _SuccessTimeRepository());

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: false,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 6)),
          canAnswer: true,
        ),
      );

      expect(controller.status, StudentQuestionTimerStatus.running);
      expect(controller.remainingSeconds, 360);
      expect(controller.formattedRemaining, '06:00');
    });

    test('expone un error de sincronización', () async {
      final controller = _buildController(repository: _FailureTimeRepository());

      addTearDown(controller.dispose);

      final result = await controller.synchronize(
        sessionToken: 'token-sintetico',
      );

      expect(result, isFalse);
      expect(controller.status, StudentQuestionTimerStatus.failure);
      expect(controller.errorMessage, 'No fue posible sincronizar el tiempo.');
    });

    test('reset limpia el tiempo sincronizado', () async {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      await controller.synchronize(sessionToken: 'token-sintetico');

      controller.reset();

      expect(controller.status, StudentQuestionTimerStatus.initial);
      expect(controller.remaining, Duration.zero);
      expect(controller.questionId, isNull);
      expect(controller.errorMessage, isNull);
      expect(elapsed.elapsed, Duration.zero);
      expect(elapsed.isRunning, isFalse);
    });

    test('aplica directamente un estado temporal '
        'del servidor', () {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 10)),
          questionId: 26,
          firstAccessAt: serverNow,
          questionDeadline: serverNow.add(const Duration(seconds: 45)),
          canAnswer: true,
        ),
      );

      expect(controller.status, StudentQuestionTimerStatus.running);
      expect(controller.questionId, 26);
      expect(controller.isTrackingQuestion(26), isTrue);
      expect(controller.isTrackingQuestion(25), isFalse);
      expect(controller.remainingSeconds, 45);
      expect(controller.formattedRemaining, '00:45');
    });

    test('aplica como vencida una pregunta bloqueada '
        'por el servidor', () {
      final controller = _buildController(repository: _SuccessTimeRepository());

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 10)),
          questionId: 25,
          firstAccessAt: serverNow.subtract(const Duration(minutes: 1)),
          questionDeadline: serverNow,
          canAnswer: false,
        ),
      );

      expect(controller.isExpired, isTrue);
      expect(controller.remainingSeconds, 0);
      expect(controller.canAnswer, isFalse);
    });

    test('reemplaza el plazo al abrir otra pregunta', () {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 10)),
          questionId: 25,
          firstAccessAt: serverNow,
          questionDeadline: serverNow.add(const Duration(seconds: 60)),
          canAnswer: true,
        ),
      );

      elapsed.advance(const Duration(seconds: 20));

      controller.refresh();

      expect(controller.remainingSeconds, 40);

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow.add(const Duration(seconds: 20)),
          attemptDeadline: serverNow.add(const Duration(minutes: 10)),
          questionId: 26,
          firstAccessAt: serverNow.add(const Duration(seconds: 20)),
          questionDeadline: serverNow.add(const Duration(seconds: 65)),
          canAnswer: true,
        ),
      );

      expect(controller.questionId, 26);
      expect(controller.remainingSeconds, 45);
      expect(elapsed.elapsed, Duration.zero);
    });

    test('no utiliza el tiempo global si la '
        'pregunta aún no tiene plazo', () {
      final controller = _buildController(repository: _SuccessTimeRepository());

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 6)),
          canAnswer: false,
        ),
      );

      expect(controller.status, StudentQuestionTimerStatus.unavailable);
      expect(controller.remainingSeconds, 0);
      expect(controller.formattedRemaining, '00:00');
      expect(controller.canAnswer, isFalse);
    });

    test('no utiliza el tiempo global si falta '
        'primer_acceso', () {
      final controller = _buildController(repository: _SuccessTimeRepository());

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 6)),
          questionId: 25,
          questionDeadline: serverNow.add(const Duration(minutes: 1)),
          canAnswer: true,
        ),
      );

      expect(controller.status, StudentQuestionTimerStatus.unavailable);
      expect(controller.remainingSeconds, 0);
    });

    test('no utiliza el tiempo global si falta '
        'pregunta_fecha_limite', () {
      final controller = _buildController(repository: _SuccessTimeRepository());

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 6)),
          questionId: 25,
          firstAccessAt: serverNow,
          canAnswer: true,
        ),
      );

      expect(controller.status, StudentQuestionTimerStatus.unavailable);
      expect(controller.remainingSeconds, 0);
    });

    test('utiliza el plazo de la pregunta '
        'y no el tiempo global', () {
      final controller = _buildController(repository: _SuccessTimeRepository());

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 6)),
          questionId: 25,
          firstAccessAt: serverNow,
          questionDeadline: serverNow.add(const Duration(minutes: 1)),
          canAnswer: true,
        ),
      );

      expect(controller.remainingSeconds, 60);
      expect(controller.formattedRemaining, '01:00');
    });

    test('descuenta diez segundos del plazo '
        'de la pregunta', () {
      final elapsed = _FakeElapsedTimeSource();

      final controller = _buildController(
        repository: _SuccessTimeRepository(),
        elapsed: elapsed,
      );

      addTearDown(controller.dispose);

      final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

      controller.applyServerTime(
        StudentQuestionTime(
          attemptId: 17,
          attemptStatus: 'en_progreso',
          controlledPerQuestion: true,
          serverNow: serverNow,
          attemptDeadline: serverNow.add(const Duration(minutes: 6)),
          questionId: 25,
          firstAccessAt: serverNow,
          questionDeadline: serverNow.add(const Duration(minutes: 1)),
          canAnswer: true,
        ),
      );

      elapsed.advance(const Duration(seconds: 10));

      controller.refresh();

      expect(controller.remainingSeconds, 50);
      expect(controller.formattedRemaining, '00:50');
    });
  });
}

StudentQuestionTimerController _buildController({
  required StudentQuestionTimeRepository repository,
  ElapsedTimeSource? elapsed,
}) {
  return StudentQuestionTimerController(
    synchronizeTime: SynchronizeStudentQuestionTime(repository: repository),
    elapsedTimeSource: elapsed,
    startTickerAutomatically: false,
  );
}

class _FakeElapsedTimeSource implements ElapsedTimeSource {
  Duration _elapsed = Duration.zero;
  bool isRunning = false;

  @override
  Duration get elapsed => _elapsed;

  @override
  void start() {
    isRunning = true;
  }

  @override
  void stop() {
    isRunning = false;
  }

  @override
  void reset() {
    _elapsed = Duration.zero;
  }

  void advance(Duration duration) {
    if (!isRunning) {
      return;
    }

    _elapsed += duration;
  }
}

class _SuccessTimeRepository implements StudentQuestionTimeRepository {
  _SuccessTimeRepository({
    this.canAnswer = true,
    this.attemptDuration = const Duration(minutes: 10),
    this.questionDuration = const Duration(minutes: 1),
  });

  final bool canAnswer;
  final Duration attemptDuration;
  final Duration questionDuration;

  @override
  Future<StudentQuestionTime> synchronize({
    required String sessionToken,
  }) async {
    final serverNow = DateTime.parse('2026-11-30T14:20:00-06:00');

    return StudentQuestionTime(
      attemptId: 17,
      attemptStatus: 'en_progreso',
      controlledPerQuestion: true,
      serverNow: serverNow,
      attemptDeadline: serverNow.add(attemptDuration),
      questionId: 25,
      firstAccessAt: serverNow,
      questionDeadline: serverNow.add(questionDuration),
      canAnswer: canAnswer,
    );
  }
}

class _FailureTimeRepository implements StudentQuestionTimeRepository {
  @override
  Future<StudentQuestionTime> synchronize({required String sessionToken}) {
    throw const ApiException(
      type: ApiFailureType.connection,
      message: 'No fue posible sincronizar el tiempo.',
    );
  }
}
