import 'dart:async';

typedef TimedAnswerSaveCallback = Future<bool> Function({
  required String sessionToken,
  required int questionId,
});

/// Coordina el guardado automático de respuestas temporizadas.
///     Las respuestas de selección se guardan inmediatamente.
///     Las respuestas de texto utilizan un periodo de espera para no enviar
///     una solicitud por cada carácter.
/// Este controlador no conserva las respuestas. El contenido permanece
/// en [SaveAnswersController].
class TimedAnswerAutosaveController {
  TimedAnswerAutosaveController({
    required this.saveAnswer,
    this._debounceDuration = const Duration(milliseconds: 500),
    this._retryDelay = const Duration(milliseconds: 150),
  });

  final TimedAnswerSaveCallback saveAnswer;

  final Duration _debounceDuration;
  final Duration _retryDelay;

  final Map<int, Timer> _timers = {};
  final Set<int> _savingQuestions = {};
  final Set<int> _pendingQuestions = {};
  final Set<int> _blockedQuestions = {};

  bool _disposed = false;

  bool isSaving(int questionId) {
    return _savingQuestions.contains(questionId);
  }

  bool isPending(int questionId) {
    return _pendingQuestions.contains(questionId);
  }

  bool isBlocked(int questionId) {
    return _blockedQuestions.contains(questionId);
  }

  /// Programa un guardado después de una edición.
  /// Utiliza [immediate] para opciones múltiples y relaciones.
  /// Usa el valor predeterminado para respuestas abiertas y código.
  void schedule({
    required String sessionToken,
    required int questionId,
    bool immediate = false,
  }) {
    if (_disposed ||
        questionId <= 0 ||
        sessionToken.trim().isEmpty ||
        isBlocked(questionId)) {
      return;
    }

    _pendingQuestions.add(questionId);
    _cancelTimer(questionId);

    final delay = immediate ? Duration.zero : _debounceDuration;

    _timers[questionId] = Timer(delay, () {
      _timers.remove(questionId);

      unawaited(
        _saveLatest(sessionToken: sessionToken, questionId: questionId),
      );
    });
  }

  /// Intenta guardar inmediatamente la versión local más reciente.
  /// Debe utilizarse antes de cambiar de pregunta y en los avisos
  /// previos al vencimiento.
  Future<bool> flush({
    required String sessionToken,
    required int questionId,
  }) async {
    if (_disposed ||
        questionId <= 0 ||
        sessionToken.trim().isEmpty ||
        isBlocked(questionId)) {
      return false;
    }

    _cancelTimer(questionId);
    _pendingQuestions.add(questionId);

    return _saveLatest(sessionToken: sessionToken, questionId: questionId);
  }

  /// Cancela cualquier guardado futuro y bloquea la pregunta.
  /// Debe ejecutarse al confirmar su vencimiento. No realiza un guardado
  /// en `00:00`, porque el backend ya puede rechazarlo.
  void expire(int questionId) {
    if (questionId <= 0) {
      return;
    }

    _cancelTimer(questionId);
    _pendingQuestions.remove(questionId);
    _blockedQuestions.add(questionId);
  }

  /// Desbloquea una pregunta después de recibir un nuevo plazo válido.
  void activate(int questionId) {
    if (questionId <= 0) {
      return;
    }

    _blockedQuestions.remove(questionId);
  }

  /// Cancela el guardado programado sin bloquear la pregunta.
  void cancel(int questionId) {
    _cancelTimer(questionId);
    _pendingQuestions.remove(questionId);
  }

  Future<bool> _saveLatest({
    required String sessionToken,
    required int questionId,
  }) async {
    if (_disposed || isBlocked(questionId)) {
      return false;
    }

    if (_savingQuestions.contains(questionId)) {
      _pendingQuestions.add(questionId);
      return false;
    }

    _savingQuestions.add(questionId);
    _pendingQuestions.remove(questionId);

    var saved = false;

    try {
      saved = await saveAnswer(
        sessionToken: sessionToken,
        questionId: questionId,
      );
    } finally {
      _savingQuestions.remove(questionId);
    }

    if (_disposed || isBlocked(questionId)) {
      return saved;
    }

    // Si hubo otra edición mientras se guardaba, programa el envío de
    // la versión más reciente sin iniciar dos solicitudes simultáneas.
    if (_pendingQuestions.contains(questionId)) {
      _cancelTimer(questionId);

      _timers[questionId] = Timer(_retryDelay, () {
        _timers.remove(questionId);

        unawaited(
          _saveLatest(sessionToken: sessionToken, questionId: questionId),
        );
      });
    }

    return saved;
  }

  void _cancelTimer(int questionId) {
    _timers.remove(questionId)?.cancel();
  }

  void reset() {
    for (final timer in _timers.values) {
      timer.cancel();
    }

    _timers.clear();
    _savingQuestions.clear();
    _pendingQuestions.clear();
    _blockedQuestions.clear();
  }

  void dispose() {
    if (_disposed) {
      return;
    }

    _disposed = true;
    reset();
  }
}
