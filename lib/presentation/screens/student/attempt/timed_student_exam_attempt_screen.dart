import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/attempts/student_exam_attempt.dart';
import '../../../../domain/entities/questions/student_exam_question.dart';
import '../../../../domain/entities/questions/student_question_type.dart';
import '../../../../domain/entities/student_exam_summary.dart';
import '../../../state/answers/save_answers_controller.dart';
import '../../../state/answers/timed_answer_autosave_controller.dart';
import '../../../state/questions/timed_exam_questions_controller.dart';
import '../../../widgets/timer/student_question_countdown.dart';
import 'widgets/matching_question_field.dart';
import 'widgets/multiple_choice_question.dart';
import 'widgets/open_question_field.dart';
import 'widgets/programming_question_field.dart';

/// Presenta un intento con control autoritativo por pregunta.
/// La pantalla:
/// - carga descriptores mediante API v2;
/// - abre únicamente la pregunta activa;
/// - muestra el plazo proporcionado por el backend;
/// - guarda automáticamente durante el tiempo permitido;
/// - bloquea la edición y avanza cuando el plazo termina.
class TimedStudentExamAttemptScreen extends StatefulWidget {
  const TimedStudentExamAttemptScreen({
    required this.exam,
    required this.attempt,
    required this.questionsController,
    required this.saveAnswersController,
    required this.onReviewRequested,
    super.key,
  });

  final StudentExamSummary exam;
  final StudentExamAttempt attempt;

  final TimedExamQuestionsController questionsController;

  final SaveAnswersController saveAnswersController;

  /// Se ejecuta cuando ya no quedan preguntas.
  /// La entrega definitiva se conectará en el siguiente bloque.
  final Future<void> Function() onReviewRequested;

  @override
  State<TimedStudentExamAttemptScreen> createState() {
    return _TimedStudentExamAttemptScreenState();
  }
}

class _TimedStudentExamAttemptScreenState
    extends State<TimedStudentExamAttemptScreen> {
  late final TimedAnswerAutosaveController _autosaveController;

  late final AppLifecycleListener _lifecycleListener;

  final Set<int> _autosaveCheckpointsHandled = <int>{};

  int? _checkpointQuestionId;

  bool _handlingExpiration = false;
  bool _openingReview = false;
  bool _isNavigatingQuestion = false;

  int? _hydratedQuestionId;

  @override
  void initState() {
    super.initState();

    _autosaveController = TimedAnswerAutosaveController(
      saveAnswer: ({required sessionToken, required questionId}) {
        return widget.saveAnswersController.save(
          sessionToken: sessionToken,
          questionId: questionId,
        );
      },
    );

    widget.questionsController.addListener(_handleQuestionsChange);

    widget.questionsController.timerController.addListener(_handleTimerChange);

    widget.saveAnswersController.addListener(_handleAnswerChange);

    _lifecycleListener = AppLifecycleListener(
      onPause: _pauseTimerUpdates,
      onHide: _pauseTimerUpdates,
      onResume: _resumeAttempt,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAttempt();
    });
  }

  @override
  void dispose() {
    widget.questionsController.removeListener(_handleQuestionsChange);

    widget.questionsController.timerController.removeListener(
      _handleTimerChange,
    );

    widget.saveAnswersController.removeListener(_handleAnswerChange);

    _lifecycleListener.dispose();
    _autosaveController.dispose();

    super.dispose();
  }

  void _handleQuestionsChange() {
    if (!mounted) {
      return;
    }

    _hydrateOpenedQuestion();

    if (widget.questionsController.isReview) {
      _scheduleReview();
    }

    setState(() {});
  }

  void _handleAnswerChange() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleTimerChange() {
    if (!mounted) {
      return;
    }

    final questionsController = widget.questionsController;

    if (questionsController.timerController.isRunning) {
      _scheduleCheckpointSave();
    }

    if (questionsController.timerController.isExpired &&
        questionsController.consumeExpiration()) {
      _scheduleExpirationHandling();
    }

    setState(() {});
  }

  void _pauseTimerUpdates() {
    widget.questionsController.timerController.pauseVisualUpdates();
  }

  void _resumeAttempt() {
    if (!mounted) {
      return;
    }

    unawaited(_resynchronizeAfterResume());
  }

  Future<void> _resynchronizeAfterResume() async {
    final synchronized = await widget.questionsController
        .resynchronizeCurrent();

    if (!mounted || !synchronized) {
      return;
    }

    if (widget.questionsController.isExpired) {
      _scheduleExpirationHandling();
    }
  }

  Future<void> _loadAttempt() async {
    final loaded = await widget.questionsController.load(
      sessionToken: widget.attempt.sessionToken,
    );

    if (!mounted || !loaded) {
      return;
    }

    _hydrateOpenedQuestion();

    if (widget.questionsController.isReview) {
      _scheduleReview();
    }
  }

  void _hydrateOpenedQuestion() {
    final opened = widget.questionsController.openedQuestion;

    if (opened == null || _hydratedQuestionId == opened.question.id) {
      return;
    }

    _hydratedQuestionId = opened.question.id;

    _checkpointQuestionId = opened.question.id;

    _autosaveCheckpointsHandled.clear();

    widget.saveAnswersController.hydrateQuestion(
      questionId: opened.question.id,
      savedAnswer:
          widget.questionsController.savedAnswers[opened.question.id] ??
          opened.savedAnswer,
    );

    if (opened.canAnswer) {
      _autosaveController.activate(opened.question.id);
    } else {
      _autosaveController.expire(opened.question.id);
    }
  }

  void _scheduleExpirationHandling() {
    if (_handlingExpiration) {
      return;
    }

    _handlingExpiration = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_handleExpiration());
    });
  }

  Future<void> _handleExpiration() async {
    if (_isNavigatingQuestion) {
      _handlingExpiration = false;
      return;
    }

    final question = widget.questionsController.currentQuestion;

    if (question == null) {
      _handlingExpiration = false;
      return;
    }

    _autosaveController.expire(question.id);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El tiempo terminó. Se conservaron '
            'las respuestas confirmadas antes '
            'del vencimiento.',
          ),
        ),
      );
    }

    final advanced = await widget.questionsController.advanceAfterExpiration();

    _handlingExpiration = false;

    if (!mounted || !advanced) {
      return;
    }

    _hydrateOpenedQuestion();

    if (widget.questionsController.isReview) {
      _scheduleReview();
    }
  }

  void _scheduleReview() {
    if (_openingReview) {
      return;
    }

    _openingReview = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_openReview());
    });
  }

  void _scheduleCheckpointSave() {
    final question = widget.questionsController.currentQuestion;

    final timer = widget.questionsController.timerController;

    if (question == null ||
        !widget.questionsController.canAnswer ||
        timer.isExpired) {
      return;
    }

    final answerState = widget.saveAnswersController.stateFor(question.id);

    if (!answerState.hasChanges && !answerState.isSaving) {
      return;
    }

    if (_checkpointQuestionId != question.id) {
      _checkpointQuestionId = question.id;
      _autosaveCheckpointsHandled.clear();
    }

    final remainingSeconds = timer.remainingSeconds;

    const checkpoints = <int>{10, 5, 2};

    if (!checkpoints.contains(remainingSeconds) ||
        _autosaveCheckpointsHandled.contains(remainingSeconds)) {
      return;
    }

    _autosaveCheckpointsHandled.add(remainingSeconds);

    unawaited(
      _autosaveController.flush(
        sessionToken: widget.attempt.sessionToken,
        questionId: question.id,
      ),
    );
  }

  Future<void> _openReview() async {
    await widget.onReviewRequested();

    if (mounted) {
      _openingReview = false;
    }
  }

  void _onAnswerChanged(StudentExamQuestion question, String answer) {
    if (!widget.questionsController.canAnswer) {
      return;
    }

    widget.saveAnswersController.setLocalAnswer(
      questionId: question.id,
      answer: answer,
    );

    final immediate =
        question.type == StudentQuestionType.multipleChoice ||
        question.type == StudentQuestionType.matching;

    _autosaveController.schedule(
      sessionToken: widget.attempt.sessionToken,
      questionId: question.id,
      immediate: immediate,
    );
  }

  Future<void> _goToNextQuestion() async {
    if (_isNavigatingQuestion) {
      return;
    }

    final question = widget.questionsController.currentQuestion;

    if (question == null || !widget.questionsController.canAnswer) {
      return;
    }

    _isNavigatingQuestion = true;

    try {
      final saved = await _autosaveController.flush(
        sessionToken: widget.attempt.sessionToken,
        questionId: question.id,
      );

      if (!saved || !mounted) {
        if (mounted) {
          _showSaveFailure(question.id);
        }

        return;
      }

      final advanced = await widget.questionsController.advance();

      if (!mounted || !advanced) {
        return;
      }

      _hydrateOpenedQuestion();

      if (widget.questionsController.isReview) {
        _scheduleReview();
      }
    } finally {
      _isNavigatingQuestion = false;
    }
  }

  Future<void> _goToPreviousQuestion() async {
    if (_isNavigatingQuestion) {
      return;
    }

    final question = widget.questionsController.currentQuestion;

    if (question == null) {
      return;
    }

    _isNavigatingQuestion = true;

    try {
      if (widget.questionsController.canAnswer) {
        final saved = await _autosaveController.flush(
          sessionToken: widget.attempt.sessionToken,
          questionId: question.id,
        );

        if (!saved || !mounted) {
          if (mounted) {
            _showSaveFailure(question.id);
          }

          return;
        }
      }

      final opened = await widget.questionsController.goBack();

      if (!mounted || !opened) {
        return;
      }

      _hydrateOpenedQuestion();
    } finally {
      _isNavigatingQuestion = false;
    }
  }

  void _showSaveFailure(int questionId) {
    final state = widget.saveAnswersController.stateFor(questionId);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          state.errorMessage ??
              'No fue posible guardar '
                  'la respuesta.',
        ),
        action: SnackBarAction(
          label: 'Reintentar',
          onPressed: () {
            unawaited(
              _autosaveController.flush(
                sessionToken: widget.attempt.sessionToken,
                questionId: questionId,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _reviewCurrentAttempt() async {
    if (_isNavigatingQuestion) {
      return;
    }

    final question = widget.questionsController.currentQuestion;

    if (question == null) {
      return;
    }

    _isNavigatingQuestion = true;

    try {
      if (widget.questionsController.canAnswer) {
        final saved = await _autosaveController.flush(
          sessionToken: widget.attempt.sessionToken,
          questionId: question.id,
        );

        if (!saved || !mounted) {
          if (mounted) {
            _showSaveFailure(question.id);
          }

          return;
        }
      }

      final advanced = await widget.questionsController.advance();

      if (!mounted || !advanced) {
        return;
      }

      if (widget.questionsController.isReview) {
        _scheduleReview();
      }
    } finally {
      _isNavigatingQuestion = false;
    }
  }

  Future<bool> _confirmExit() async {
    final hasPending = widget.saveAnswersController.hasPendingAnswers;

    final message = hasPending
        ? 'Existen respuestas pendientes o '
              'con errores de guardado. Si sales, '
              'los cambios no confirmados pueden '
              'perderse.'
        : 'Puedes salir y reanudar el examen. '
              'El tiempo de la pregunta continuará '
              'transcurriendo.';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Salir del examen'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Continuar examen'),
            ),
            ElevatedButton(
              key: const Key('confirm-exit-timed-attempt-button'),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Salir'),
            ),
          ],
        );
      },
    );

    return confirmed ?? false;
  }

  Future<void> _requestExit() async {
    final confirmed = await _confirmExit();

    if (!confirmed || !mounted) {
      return;
    }

    widget.questionsController.timerController.pauseVisualUpdates();

    _autosaveController.reset();
    _checkpointQuestionId = null;
    _autosaveCheckpointsHandled.clear();
    widget.questionsController.reset();
    widget.saveAnswersController.reset();

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.questionsController;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          await _requestExit();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('timed-attempt-exit-button'),
            onPressed: controller.isLoading ? null : _requestExit,
            tooltip: 'Salir del examen',
            icon: const Icon(Icons.close),
          ),
          title: Text(
            widget.exam.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SafeArea(child: _buildContent(controller)),
      ),
    );
  }

  Widget _buildContent(TimedExamQuestionsController controller) {
    return switch (controller.status) {
      TimedExamQuestionsStatus.initial ||
      TimedExamQuestionsStatus.loadingDescriptors ||
      TimedExamQuestionsStatus.openingQuestion =>
        const _TimedQuestionsLoadingState(),

      TimedExamQuestionsStatus.failure => _TimedQuestionsErrorState(
        message:
            controller.errorMessage ??
            'No fue posible cargar '
                'la pregunta.',
        onRetry: () {
          unawaited(controller.retry());
        },
      ),

      TimedExamQuestionsStatus.review => const _TimedReviewState(),

      TimedExamQuestionsStatus.ready ||
      TimedExamQuestionsStatus.expired => _buildQuestionContent(controller),
    };
  }

  Widget _buildQuestionContent(TimedExamQuestionsController controller) {
    final question = controller.currentQuestion;

    if (question == null) {
      return const _TimedQuestionsLoadingState();
    }

    final saveState = widget.saveAnswersController.stateFor(question.id);

    final canAnswer = controller.canAnswer && !saveState.isSaving;

    return Column(
      children: [
        _TimedAttemptHeader(exam: widget.exam, controller: controller),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey<String>('timed-question-${question.id}'),
            primary: true,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.mobileHorizontal,
              AppSpacing.sm,
              AppSpacing.mobileHorizontal,
              48,
            ),
            child: _TimedQuestionCard(
              question: question,
              answer: saveState.localAnswer,
              saveState: saveState,
              canAnswer: canAnswer,
              onChanged: (answer) {
                _onAnswerChanged(question, answer);
              },
            ),
          ),
        ),
        _TimedQuestionNavigation(
          controller: controller,
          isSaving: saveState.isSaving,
          onPrevious: _goToPreviousQuestion,
          onNext: _goToNextQuestion,
          onReview: () {
            unawaited(_reviewCurrentAttempt());
          },
        ),
      ],
    );
  }
}

class _TimedAttemptHeader extends StatelessWidget {
  const _TimedAttemptHeader({required this.exam, required this.controller});

  final StudentExamSummary exam;

  final TimedExamQuestionsController controller;

  @override
  Widget build(BuildContext context) {
    final progress = controller.totalQuestions == 0
        ? 0.0
        : controller.currentQuestionNumber / controller.totalQuestions;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.mobileHorizontal,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(exam.subject, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 360) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Pregunta '
                      '${controller.currentQuestionNumber} '
                      'de ${controller.totalQuestions}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: StudentQuestionCountdown(
                        controller: controller.timerController,
                      ),
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      'Pregunta '
                      '${controller.currentQuestionNumber} '
                      'de ${controller.totalQuestions}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StudentQuestionCountdown(
                    controller: controller.timerController,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            borderRadius: BorderRadius.circular(AppRadii.circular),
          ),
        ],
      ),
    );
  }
}

class _TimedQuestionCard extends StatelessWidget {
  const _TimedQuestionCard({
    required this.question,
    required this.answer,
    required this.saveState,
    required this.canAnswer,
    required this.onChanged,
  });

  final StudentExamQuestion question;
  final String answer;
  final AnswerSaveState saveState;
  final bool canAnswer;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TimedQuestionTypeBadge(type: question.type),
            const SizedBox(height: AppSpacing.lg),
            Text(
              question.prompt,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            IgnorePointer(
              ignoring: !canAnswer,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: canAnswer ? 1 : 0.65,
                child: _TimedQuestionAnswerField(
                  question: question,
                  answer: answer,
                  canAnswer: canAnswer,
                  onChanged: onChanged,
                ),
              ),
            ),
            if (!canAnswer) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                key: const Key('timed-question-read-only-message'),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
                child: Text(
                  'Esta pregunta ya no puede '
                  'modificarse.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onErrorContainer),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            _TimedSaveIndicator(state: saveState),
          ],
        ),
      ),
    );
  }
}

class _TimedQuestionAnswerField extends StatelessWidget {
  const _TimedQuestionAnswerField({
    required this.question,
    required this.answer,
    required this.canAnswer,
    required this.onChanged,
  });

  final StudentExamQuestion question;
  final String answer;
  final bool canAnswer;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return switch (question.type) {
      StudentQuestionType.open => OpenQuestionField(
        questionId: question.id,
        initialAnswer: answer,
        onChanged: onChanged,
      ),

      StudentQuestionType.multipleChoice => MultipleChoiceQuestion(
        questionId: question.id,
        options: question.options,
        selectedAnswer: answer,
        onChanged: onChanged,
        enabled: canAnswer,
      ),

      StudentQuestionType.matching => MatchingQuestionField(
        questionId: question.id,
        columns: question.matchingColumns,
        pairs: question.matchingPairs,
        initialAnswer: answer,
        onChanged: onChanged,
        enabled: canAnswer,
      ),

      StudentQuestionType.programming => ProgrammingQuestionField(
        questionId: question.id,
        initialAnswer: answer,
        onChanged: onChanged,
      ),
    };
  }
}

class _TimedQuestionTypeBadge extends StatelessWidget {
  const _TimedQuestionTypeBadge({required this.type});

  final StudentQuestionType type;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final label = switch (type) {
      StudentQuestionType.open => 'Respuesta abierta',
      StudentQuestionType.multipleChoice => 'Opción múltiple',
      StudentQuestionType.matching => 'Relación de columnas',
      StudentQuestionType.programming => 'Programación',
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadii.circular),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: colors.primary, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _TimedQuestionNavigation extends StatelessWidget {
  const _TimedQuestionNavigation({
    required this.controller,
    required this.isSaving,
    required this.onPrevious,
    required this.onNext,
    required this.onReview,
  });

  final TimedExamQuestionsController controller;
  final bool isSaving;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final canGoBack = controller.canGoBack && !isSaving;

    final canContinue = controller.canAdvance && !isSaving;

    final previousButton = OutlinedButton.icon(
      key: const Key('previous-timed-question-button'),
      onPressed: canGoBack ? onPrevious : null,
      icon: const Icon(Icons.arrow_back),
      label: const Text('Anterior'),
    );

    final nextButton = controller.isLastQuestion
        ? ElevatedButton.icon(
            key: const Key('review-timed-answers-button'),
            onPressed: canContinue ? onReview : null,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Revisar'),
          )
        : ElevatedButton.icon(
            key: const Key('next-timed-question-button'),
            onPressed: canContinue ? onNext : null,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Siguiente'),
          );

    return Material(
      elevation: 8,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.mobileHorizontal),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 340) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    previousButton,
                    const SizedBox(height: AppSpacing.sm),
                    nextButton,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: previousButton),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: nextButton),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TimedSaveIndicator extends StatelessWidget {
  const _TimedSaveIndicator({required this.state});

  final AnswerSaveState state;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final (icon, label, color) = switch (state.status) {
      AnswerSaveStatus.unchanged => (
        Icons.cloud_done_outlined,
        'Respuesta sincronizada',
        colors.primary,
      ),
      AnswerSaveStatus.pending => (
        Icons.cloud_upload_outlined,
        'Guardado pendiente',
        colors.tertiary,
      ),
      AnswerSaveStatus.saving => (
        Icons.sync,
        'Guardando respuesta...',
        colors.primary,
      ),
      AnswerSaveStatus.saved => (
        Icons.cloud_done_outlined,
        'Respuesta guardada',
        colors.primary,
      ),
      AnswerSaveStatus.failure => (
        Icons.cloud_off_outlined,
        state.errorMessage ?? 'No fue posible guardar',
        colors.error,
      ),
    };

    return Row(
      children: [
        Icon(icon, size: AppDimensions.iconSmall, color: color),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _TimedQuestionsLoadingState extends StatelessWidget {
  const _TimedQuestionsLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: AppSpacing.md),
          Text('Cargando pregunta...'),
        ],
      ),
    );
  }
}

class _TimedQuestionsErrorState extends StatelessWidget {
  const _TimedQuestionsErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.mobileHorizontal),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: AppSpacing.md),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              key: const Key('retry-timed-question-button'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimedReviewState extends StatelessWidget {
  const _TimedReviewState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
