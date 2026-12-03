import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../domain/entities/questions/student_question_time.dart';
import '../../../domain/usecases/questions/synchronize_student_question_time.dart';
import 'elapsed_time_source.dart';

enum StudentQuestionTimerStatus {
  initial,
  synchronizing,
  running,
  expired,
  unavailable,
  failure,
}

/// Administra el tiempo autoritativo de una pregunta.
/// La fuente de verdad es la combinación de:
/// - `servidor_ahora`, recibido desde el backend;
/// - el plazo efectivo del intento o pregunta;
/// - tiempo monotónico transcurrido mediante [Stopwatch].
/// [Timer.periodic] solo solicita actualizaciones visuales.
class StudentQuestionTimerController extends ChangeNotifier {
  StudentQuestionTimerController({
    required this.synchronizeTime,
    ElapsedTimeSource? elapsedTimeSource,
    this._tickInterval = const Duration(milliseconds: 250),
    this._startTickerAutomatically = true,
  }) : _elapsedTimeSource = elapsedTimeSource ?? StopwatchElapsedTimeSource();

  final SynchronizeStudentQuestionTime synchronizeTime;
  final ElapsedTimeSource _elapsedTimeSource;
  final Duration _tickInterval;
  final bool _startTickerAutomatically;

  StudentQuestionTimerStatus _status = StudentQuestionTimerStatus.initial;

  StudentQuestionTime? _time;
  DateTime? _serverTimeAtSync;
  DateTime? _effectiveDeadline;

  Duration _remaining = Duration.zero;
  String? _errorMessage;

  Timer? _ticker;
  bool _expirationNotified = false;

  StudentQuestionTimerStatus get status => _status;

  StudentQuestionTime? get time => _time;

  String? get errorMessage => _errorMessage;

  Duration get remaining => _remaining;

  bool get isSynchronizing {
    return _status == StudentQuestionTimerStatus.synchronizing;
  }

  bool get isRunning {
    return _status == StudentQuestionTimerStatus.running;
  }

  bool get isExpired {
    return _status == StudentQuestionTimerStatus.expired;
  }

  bool get canAnswer {
    return isRunning && (_time?.canAnswer ?? false);
  }

  int? get questionId => _time?.questionId;

  DateTime? get effectiveDeadline {
    return _effectiveDeadline;
  }

  /// Tiempo restante redondeado hacia arriba.
  /// Por ejemplo, 1.2 segundos se presenta como 2 segundos.
  int get remainingSeconds {
    final milliseconds = _remaining.inMilliseconds;

    if (milliseconds <= 0) {
      return 0;
    }

    return (milliseconds + 999) ~/ 1000;
  }

  String get formattedRemaining {
    final seconds = remainingSeconds;
    final minutesPart = seconds ~/ 60;
    final secondsPart = seconds % 60;

    return '${minutesPart.toString().padLeft(2, '0')}:'
        '${secondsPart.toString().padLeft(2, '0')}';
  }

  bool get isWarning {
    final seconds = remainingSeconds;

    return seconds > 10 && seconds <= 30;
  }

  bool get isCritical {
    final seconds = remainingSeconds;

    return seconds > 0 && seconds <= 10;
  }

  bool isTrackingQuestion(int questionId) {
    return _time?.questionId == questionId;
  }

  /// Aplica directamente un estado temporal recibido del backend.
  /// Se utiliza después de `open-question`, cuya respuesta ya contiene
  /// `servidor_ahora`, `fecha_limite` y `pregunta_fecha_limite`.
  void applyServerTime(StudentQuestionTime value) {
    _cancelTicker();

    _elapsedTimeSource.stop();
    _elapsedTimeSource.reset();

    _time = value;
    _serverTimeAtSync = value.serverNow;
    _effectiveDeadline = value.effectiveDeadline;

    _errorMessage = null;
    _expirationNotified = false;

    if (value.controlledPerQuestion && !value.hasOpenedQuestion) {
      _status = StudentQuestionTimerStatus.unavailable;

      _remaining = Duration.zero;

      _errorMessage =
          'La pregunta todavía no tiene un '
          'plazo de respuesta activo.';

      notifyListeners();
      return;
    }

    if (!_isTimeAvailable(value)) {
      _status = StudentQuestionTimerStatus.unavailable;

      _remaining = Duration.zero;

      notifyListeners();
      return;
    }

    _elapsedTimeSource.start();

    _recalculate(notify: false);

    if (_remaining == Duration.zero || !value.canAnswer) {
      _expire(notify: false);

      notifyListeners();
      return;
    }

    _status = StudentQuestionTimerStatus.running;

    if (_startTickerAutomatically) {
      _startTicker();
    }

    notifyListeners();
  }

  /// Sincroniza el reloj con el backend.
  /// Debe ejecutarse:
  /// - después de abrir una pregunta;
  /// - al reanudar la aplicación;
  /// - cuando el backend informa un cambio temporal.
  Future<bool> synchronize({required String sessionToken}) async {
    if (isSynchronizing) {
      return false;
    }

    _cancelTicker();
    _elapsedTimeSource.stop();
    _elapsedTimeSource.reset();

    _status = StudentQuestionTimerStatus.synchronizing;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await synchronizeTime(sessionToken: sessionToken);

      _time = result;
      _serverTimeAtSync = result.serverNow;
      _effectiveDeadline = result.effectiveDeadline;
      _expirationNotified = false;

      _elapsedTimeSource.reset();
      _elapsedTimeSource.start();

      _recalculate(notify: false);

      if (!_isTimeAvailable(result)) {
        _status = StudentQuestionTimerStatus.unavailable;
        _remaining = Duration.zero;
        _elapsedTimeSource.stop();
        notifyListeners();

        return true;
      }

      if (_remaining == Duration.zero || !result.canAnswer) {
        _expire(notify: false);
        notifyListeners();

        return true;
      }

      _status = StudentQuestionTimerStatus.running;

      if (_startTickerAutomatically) {
        _startTicker();
      }

      notifyListeners();

      return true;
    } on ApiException catch (error) {
      _applyFailure(error.message);
      return false;
    } on FormatException catch (error) {
      _applyFailure(error.message);
      return false;
    } catch (_) {
      _applyFailure(
        'Ocurrió un error inesperado al '
        'sincronizar el tiempo.',
      );
      return false;
    }
  }

  /// Recalcula el tiempo restante.
  /// Es público para permitir una actualización inmediata al regresar
  /// del segundo plano y para realizar pruebas deterministas.
  void refresh() {
    if (_status != StudentQuestionTimerStatus.running) {
      return;
    }

    _recalculate();
  }

  /// Detiene únicamente las actualizaciones visuales.
  /// El tiempo autoritativo continúa transcurriendo porque la fuente
  /// monotónica no se reinicia.
  void pauseVisualUpdates() {
    _cancelTicker();
  }

  /// Reactiva las actualizaciones visuales y recalcula inmediatamente.
  /// Para pausas prolongadas debe llamarse también a [synchronize].
  void resumeVisualUpdates() {
    if (_status != StudentQuestionTimerStatus.running) {
      return;
    }

    _recalculate();

    if (_status == StudentQuestionTimerStatus.running &&
        _startTickerAutomatically) {
      _startTicker();
    }
  }

  /// Consume una única notificación de vencimiento.
  /// Permite que la pantalla ejecute el avance automático una sola vez,
  /// aunque varios listeners observen el estado vencido.
  bool takeExpirationNotification() {
    if (!isExpired || _expirationNotified) {
      return false;
    }

    _expirationNotified = true;
    return true;
  }

  void _startTicker() {
    _cancelTicker();

    _ticker = Timer.periodic(_tickInterval, (_) {
      _recalculate();
    });
  }

  void _recalculate({bool notify = true}) {
    final serverTime = _serverTimeAtSync;
    final deadline = _effectiveDeadline;

    if (serverTime == null || deadline == null) {
      _remaining = Duration.zero;
      _status = StudentQuestionTimerStatus.unavailable;

      if (notify) {
        notifyListeners();
      }

      return;
    }

    final estimatedServerNow = serverTime.add(_elapsedTimeSource.elapsed);

    final difference = deadline.difference(estimatedServerNow);

    _remaining = difference.isNegative ? Duration.zero : difference;

    if (_remaining == Duration.zero) {
      _expire(notify: notify);
      return;
    }

    if (notify) {
      notifyListeners();
    }
  }

  void _expire({required bool notify}) {
    _cancelTicker();
    _elapsedTimeSource.stop();

    _remaining = Duration.zero;
    _status = StudentQuestionTimerStatus.expired;

    if (notify) {
      notifyListeners();
    }
  }

  bool _isTimeAvailable(StudentQuestionTime value) {
    if (!value.isAttemptOpen) {
      return false;
    }

    if (value.controlledPerQuestion) {
      return value.hasOpenedQuestion && value.effectiveDeadline != null;
    }

    return value.effectiveDeadline != null;
  }

  void _applyFailure(String message) {
    _cancelTicker();
    _elapsedTimeSource.stop();

    _status = StudentQuestionTimerStatus.failure;
    _remaining = Duration.zero;
    _errorMessage = message;
    notifyListeners();
  }

  void _cancelTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void reset() {
    _cancelTicker();

    _elapsedTimeSource.stop();
    _elapsedTimeSource.reset();

    _status = StudentQuestionTimerStatus.initial;
    _time = null;
    _serverTimeAtSync = null;
    _effectiveDeadline = null;
    _remaining = Duration.zero;
    _errorMessage = null;
    _expirationNotified = false;

    notifyListeners();
  }

  @override
  void dispose() {
    _cancelTicker();
    _elapsedTimeSource.stop();

    super.dispose();
  }
}
