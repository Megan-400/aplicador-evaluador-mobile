import 'package:aplicador_evaluador_mobile/core/theme/app_theme.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/questions/student_question_time.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/questions/student_question_time_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/questions/synchronize_student_question_time.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/elapsed_time_source.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/timer/student_question_timer_controller.dart';
import 'package:aplicador_evaluador_mobile/presentation/widgets/timer/student_question_countdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<_Dependencies> buildCountdown(
    WidgetTester tester, {
    Duration questionDuration = const Duration(minutes: 1),
    Duration elapsed = Duration.zero,
    bool canAnswer = true,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    final elapsedTimeSource = _FakeElapsedTimeSource();

    final timerController = StudentQuestionTimerController(
      synchronizeTime: SynchronizeStudentQuestionTime(
        repository: _UnusedTimeRepository(),
      ),
      elapsedTimeSource: elapsedTimeSource,
      startTickerAutomatically: false,
    );

    addTearDown(timerController.dispose);

    final serverNow = DateTime.parse('2026-12-01T13:00:00-06:00');

    timerController.applyServerTime(
      StudentQuestionTime(
        attemptId: 17,
        attemptStatus: 'en_progreso',
        controlledPerQuestion: true,
        serverNow: serverNow,
        attemptDeadline: serverNow.add(const Duration(minutes: 10)),
        questionId: 25,
        firstAccessAt: serverNow,
        questionDeadline: serverNow.add(questionDuration),
        canAnswer: canAnswer,
      ),
    );

    if (elapsed > Duration.zero) {
      elapsedTimeSource.advance(elapsed);
      timerController.refresh();
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: Scaffold(
          body: Center(
            child: StudentQuestionCountdown(controller: timerController),
          ),
        ),
      ),
    );

    await tester.pump();

    return _Dependencies(
      timerController: timerController,
      elapsedTimeSource: elapsedTimeSource,
    );
  }

  testWidgets('muestra el tiempo restante en estado normal', (tester) async {
    final dependencies = await buildCountdown(tester);

    expect(find.byKey(const Key('student-question-countdown')), findsOneWidget);

    expect(
      find.byKey(const Key('student-question-countdown-value')),
      findsOneWidget,
    );

    expect(find.text('Tiempo restante'), findsOneWidget);

    expect(find.text('01:00'), findsOneWidget);

    expect(dependencies.timerController.isRunning, isTrue);

    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
  });

  testWidgets('muestra advertencia en los últimos 30 segundos', (tester) async {
    final dependencies = await buildCountdown(
      tester,
      elapsed: const Duration(seconds: 31),
    );

    expect(dependencies.timerController.remainingSeconds, 29);

    expect(dependencies.timerController.isWarning, isTrue);

    expect(dependencies.timerController.isCritical, isFalse);

    expect(find.text('El tiempo está por terminar'), findsOneWidget);

    expect(find.text('00:29'), findsOneWidget);

    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
  });

  testWidgets('muestra estado crítico en los últimos 10 segundos', (
    tester,
  ) async {
    final dependencies = await buildCountdown(
      tester,
      elapsed: const Duration(seconds: 51),
    );

    expect(dependencies.timerController.remainingSeconds, 9);

    expect(dependencies.timerController.isWarning, isFalse);

    expect(dependencies.timerController.isCritical, isTrue);

    expect(find.text('Últimos segundos'), findsOneWidget);

    expect(find.text('00:09'), findsOneWidget);
  });

  testWidgets('muestra tiempo agotado al vencer la pregunta', (tester) async {
    final dependencies = await buildCountdown(
      tester,
      elapsed: const Duration(minutes: 1),
    );

    expect(dependencies.timerController.isExpired, isTrue);

    expect(dependencies.timerController.canAnswer, isFalse);

    expect(dependencies.timerController.remainingSeconds, 0);

    expect(find.text('Tiempo agotado'), findsOneWidget);

    expect(find.text('00:00'), findsOneWidget);

    expect(find.byIcon(Icons.timer_off_outlined), findsOneWidget);
  });

  testWidgets(
    'muestra tiempo agotado cuando el servidor bloquea la respuesta',
    (tester) async {
      final dependencies = await buildCountdown(
        tester,
        questionDuration: const Duration(minutes: 1),
        canAnswer: false,
      );

      expect(dependencies.timerController.isExpired, isTrue);

      expect(dependencies.timerController.canAnswer, isFalse);

      expect(find.text('Tiempo agotado'), findsOneWidget);

      expect(find.text('00:00'), findsOneWidget);
    },
  );

  testWidgets('actualiza el texto cuando cambia el controlador', (
    tester,
  ) async {
    final dependencies = await buildCountdown(tester);

    expect(find.text('01:00'), findsOneWidget);

    dependencies.elapsedTimeSource.advance(const Duration(seconds: 15));

    dependencies.timerController.refresh();

    await tester.pump();

    expect(find.text('01:00'), findsNothing);

    expect(find.text('00:45'), findsOneWidget);
  });

  testWidgets('activa una región semántica durante el estado crítico', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    try {
      await buildCountdown(tester, elapsed: const Duration(seconds: 51));

      final countdown = find.byKey(const Key('student-question-countdown'));

      expect(countdown, findsOneWidget);

      final semanticsNode = tester.getSemantics(countdown);

      expect(semanticsNode.label, 'Últimos segundos');

      expect(semanticsNode.value, '00:09');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('actualiza la semántica cuando el tiempo se agota', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    try {
      await buildCountdown(tester, elapsed: const Duration(minutes: 1));

      final countdown = find.byKey(const Key('student-question-countdown'));

      expect(countdown, findsOneWidget);

      final semanticsNode = tester.getSemantics(countdown);

      expect(semanticsNode.label, 'Tiempo agotado');

      expect(semanticsNode.value, '00:00');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('funciona con el tema claro', (tester) async {
    await buildCountdown(tester, themeMode: ThemeMode.light);

    final context = tester.element(find.byType(StudentQuestionCountdown));

    expect(Theme.of(context).brightness, Brightness.light);

    expect(find.text('Tiempo restante'), findsOneWidget);
  });

  testWidgets('funciona con el tema oscuro', (tester) async {
    await buildCountdown(tester, themeMode: ThemeMode.dark);

    final context = tester.element(find.byType(StudentQuestionCountdown));

    expect(Theme.of(context).brightness, Brightness.dark);

    expect(find.text('Tiempo restante'), findsOneWidget);

    expect(find.text('01:00'), findsOneWidget);
  });

  testWidgets('conserva cifras de ancho estable en el contador', (
    tester,
  ) async {
    final dependencies = await buildCountdown(tester);

    final initialText = tester.widget<Text>(
      find.byKey(const Key('student-question-countdown-value')),
    );

    expect(initialText.data, '01:00');

    expect(initialText.style?.fontFeatures, isNotEmpty);

    dependencies.elapsedTimeSource.advance(const Duration(seconds: 9));

    dependencies.timerController.refresh();

    await tester.pump();

    final updatedText = tester.widget<Text>(
      find.byKey(const Key('student-question-countdown-value')),
    );

    expect(updatedText.data, '00:51');

    expect(updatedText.style?.fontFeatures, isNotEmpty);
  });
}

class _Dependencies {
  const _Dependencies({
    required this.timerController,
    required this.elapsedTimeSource,
  });

  final StudentQuestionTimerController timerController;

  final _FakeElapsedTimeSource elapsedTimeSource;
}

/// El caso de uso es obligatorio para construir el controlador,
/// pero estas pruebas aplican directamente el tiempo devuelto por
/// `open-question`.
class _UnusedTimeRepository implements StudentQuestionTimeRepository {
  @override
  Future<StudentQuestionTime> synchronize({required String sessionToken}) {
    throw StateError(
      'La sincronización remota no debe ejecutarse '
      'en estas pruebas.',
    );
  }
}

class _FakeElapsedTimeSource implements ElapsedTimeSource {
  Duration _elapsed = Duration.zero;
  bool _isRunning = false;

  @override
  Duration get elapsed => _elapsed;

  @override
  void start() {
    _isRunning = true;
  }

  @override
  void stop() {
    _isRunning = false;
  }

  @override
  void reset() {
    _elapsed = Duration.zero;
  }

  void advance(Duration duration) {
    if (!_isRunning) {
      return;
    }

    _elapsed += duration;
  }
}
