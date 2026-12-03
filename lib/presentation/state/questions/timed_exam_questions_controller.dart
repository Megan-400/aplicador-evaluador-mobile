import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../domain/entities/questions/student_exam_question.dart';
import '../../../domain/entities/questions/student_exam_question_descriptors.dart';
import '../../../domain/entities/questions/student_opened_question.dart';
import '../../../domain/entities/questions/student_question_descriptor.dart';
import '../../../domain/usecases/questions/load_student_question_descriptors.dart';
import '../../../domain/usecases/questions/open_student_question.dart';
import '../timer/student_question_timer_controller.dart';

enum TimedExamQuestionsStatus {
  initial,
  loadingDescriptors,
  openingQuestion,
  ready,
  expired,
  review,
  failure,
}

/// Coordina la navegación protegida de preguntas temporizadas.
///
/// El controlador:
///
/// - carga descriptores mediante `questions/v2`;
/// - abre individualmente la pregunta activa;
/// - conserva en memoria las preguntas previamente abiertas;
/// - aplica el plazo recibido por `open-question`;
/// - resincroniza el reloj al reanudar la aplicación;
/// - evita aperturas y avances simultáneos;
/// - no expone preguntas futuras antes de abrirlas.
class TimedExamQuestionsController extends ChangeNotifier {
  TimedExamQuestionsController({
    required this.loadDescriptors,
    required this.openQuestion,
    required this.timerController,
  });

  final LoadStudentQuestionDescriptors loadDescriptors;

  final OpenStudentQuestion openQuestion;

  final StudentQuestionTimerController timerController;

  TimedExamQuestionsStatus _status = TimedExamQuestionsStatus.initial;

  StudentExamQuestionDescriptors? _descriptorCollection;

  StudentOpenedQuestion? _openedQuestion;

  final Map<int, StudentOpenedQuestion> _openedQuestions =
      <int, StudentOpenedQuestion>{};

  int _currentIndex = 0;

  String? _sessionToken;
  String? _errorMessage;

  bool _isAdvancing = false;
  bool _disposed = false;

  TimedExamQuestionsStatus get status {
    return _status;
  }

  StudentExamQuestionDescriptors? get descriptorCollection {
    return _descriptorCollection;
  }

  List<StudentQuestionDescriptor> get descriptors {
    return _descriptorCollection?.questions ??
        const <StudentQuestionDescriptor>[];
  }

  StudentOpenedQuestion? get openedQuestion {
    return _openedQuestion;
  }

  StudentExamQuestion? get currentQuestion {
    return _openedQuestion?.question;
  }

  StudentQuestionDescriptor? get currentDescriptor {
    if (_currentIndex < 0 || _currentIndex >= descriptors.length) {
      return null;
    }

    return descriptors[_currentIndex];
  }

  int get currentIndex {
    return _currentIndex;
  }

  int get totalQuestions {
    return descriptors.length;
  }

  int get currentQuestionNumber {
    if (descriptors.isEmpty) {
      return 0;
    }

    return _currentIndex + 1;
  }

  String? get errorMessage {
    return _errorMessage;
  }

  bool get isLoading {
    return _status == TimedExamQuestionsStatus.loadingDescriptors ||
        _status == TimedExamQuestionsStatus.openingQuestion;
  }

  bool get isReady {
    return _status == TimedExamQuestionsStatus.ready && _openedQuestion != null;
  }

  bool get isExpired {
    return _status == TimedExamQuestionsStatus.expired;
  }

  bool get isReview {
    return _status == TimedExamQuestionsStatus.review;
  }

  bool get isLastQuestion {
    return descriptors.isNotEmpty && _currentIndex == descriptors.length - 1;
  }

  bool get canGoBack {
    return _currentIndex > 0 && !isLoading && !_isAdvancing;
  }

  bool get canAdvance {
    return isReady && !isLoading && !_isAdvancing;
  }

  bool get isAdvancing {
    return _isAdvancing;
  }

  bool get canAnswer {
    final opened = _openedQuestion;

    if (!isReady || opened == null) {
      return false;
    }

    return timerController.canAnswer &&
        opened.canAnswer &&
        timerController.isTrackingQuestion(opened.question.id);
  }

  /// Preguntas abiertas durante esta ejecución.
  Map<int, StudentOpenedQuestion> get openedQuestions {
    return Map<int, StudentOpenedQuestion>.unmodifiable(_openedQuestions);
  }

  /// Respuestas guardadas incluidas en `questions/v2`.
  Map<int, String> get savedAnswers {
    return _descriptorCollection?.savedAnswers ?? const <int, String>{};
  }

  /// Carga los descriptores protegidos y abre la primera pregunta.
  Future<bool> load({required String sessionToken}) async {
    if (isLoading || _isAdvancing) {
      return false;
    }

    final normalizedToken = sessionToken.trim();

    if (normalizedToken.isEmpty) {
      _applyFailure(
        'La sesión del intento no está '
        'disponible.',
      );

      return false;
    }

    _sessionToken = normalizedToken;
    _status = TimedExamQuestionsStatus.loadingDescriptors;

    _descriptorCollection = null;
    _openedQuestion = null;
    _openedQuestions.clear();

    _currentIndex = 0;
    _errorMessage = null;
    _isAdvancing = false;

    timerController.reset();
    _notify();

    try {
      final result = await loadDescriptors(sessionToken: normalizedToken);

      if (_disposed) {
        return false;
      }

      if (result.contractVersion != 2) {
        throw FormatException(
          'La versión del contrato de '
          'preguntas no es compatible: '
          '${result.contractVersion}.',
        );
      }

      if (!result.requiresOpeningQuestion) {
        throw const FormatException(
          'El contrato no requiere abrir '
          'individualmente cada pregunta.',
        );
      }

      if (!result.controlledPerQuestion) {
        throw const FormatException(
          'El intento no tiene habilitado '
          'el control por pregunta.',
        );
      }

      _descriptorCollection = result;

      if (result.questions.isEmpty) {
        _status = TimedExamQuestionsStatus.review;

        _notify();
        return true;
      }

      return await _openAtIndex(index: 0, useCache: false);
    } on ApiException catch (error) {
      _applyFailure(error.message);
      return false;
    } on FormatException catch (error) {
      _applyFailure(error.message);
      return false;
    } catch (_) {
      _applyFailure(
        'Ocurrió un error inesperado al '
        'cargar las preguntas.',
      );

      return false;
    }
  }

  /// Abre una pregunta mediante el contrato v2.
  ///
  /// Las preguntas futuras nunca se obtienen durante la carga inicial.
  Future<bool> openAt(int index) async {
    if (isLoading || _isAdvancing || index < 0 || index >= descriptors.length) {
      return false;
    }

    return _openAtIndex(index: index, useCache: true);
  }

  /// Avanza a la siguiente pregunta.
  ///
  /// Si la pregunta actual es la última, abre la revisión.
  Future<bool> advance() async {
    if (!canAdvance) {
      return false;
    }

    if (isLastQuestion) {
      _status = TimedExamQuestionsStatus.review;

      timerController.reset();
      _notify();

      return true;
    }

    _isAdvancing = true;
    _notify();

    try {
      return await _openAtIndex(index: _currentIndex + 1, useCache: false);
    } finally {
      _isAdvancing = false;
      _notify();
    }
  }

  /// Regresa a una pregunta previamente abierta.
  ///
  /// El contenido se obtiene de la caché, pero el plazo vuelve a
  /// sincronizarse con el backend.
  Future<bool> goBack() async {
    if (!canGoBack) {
      return false;
    }

    return _openAtIndex(index: _currentIndex - 1, useCache: true);
  }

  /// Procesa una única señal de vencimiento.
  bool consumeExpiration() {
    if (!timerController.takeExpirationNotification()) {
      return false;
    }

    _status = TimedExamQuestionsStatus.expired;

    _notify();
    return true;
  }

  /// Continúa después de que la pregunta venció.
  ///
  /// No guarda al llegar a `00:00`. El guardado debe realizarse durante
  /// el plazo permitido.
  Future<bool> advanceAfterExpiration() async {
    if (!isExpired || _isAdvancing) {
      return false;
    }

    if (isLastQuestion) {
      _status = TimedExamQuestionsStatus.review;

      timerController.reset();
      _notify();

      return true;
    }

    _isAdvancing = true;
    _notify();

    try {
      return await _openAtIndex(index: _currentIndex + 1, useCache: false);
    } finally {
      _isAdvancing = false;
      _notify();
    }
  }

  /// Resincroniza el tiempo de la pregunta activa.
  ///
  /// Se ejecuta al volver del segundo plano. La respuesta debe seguir
  /// identificando exactamente la pregunta mostrada en pantalla.
  Future<bool> resynchronizeCurrent() async {
    final token = _sessionToken;
    final opened = _openedQuestion;

    if (token == null ||
        token.isEmpty ||
        opened == null ||
        isLoading ||
        _isAdvancing) {
      return false;
    }

    final activeQuestionId = opened.question.id;

    try {
      final result = await openQuestion(
        sessionToken: token,
        questionId: activeQuestionId,
      );

      if (_disposed) {
        return false;
      }

      if (result.question.id != activeQuestionId) {
        throw const FormatException(
          'La pregunta resincronizada no '
          'corresponde a la pregunta activa.',
        );
      }

      if (result.time.questionId != activeQuestionId) {
        throw const FormatException(
          'El servidor no devolvió el plazo '
          'de la pregunta activa.',
        );
      }

      if (!result.time.hasOpenedQuestion) {
        throw const FormatException(
          'La pregunta activa no contiene '
          'un plazo de respuesta válido.',
        );
      }

      timerController.applyServerTime(result.time);

      if (!timerController.isTrackingQuestion(activeQuestionId)) {
        throw const FormatException(
          'El temporizador no pudo asociarse '
          'con la pregunta activa.',
        );
      }

      _openedQuestions[activeQuestionId] = result;

      _openedQuestion = result;

      _status = timerController.isExpired || !result.canAnswer
          ? TimedExamQuestionsStatus.expired
          : TimedExamQuestionsStatus.ready;

      _errorMessage = null;
      _notify();

      return true;
    } on ApiException catch (error) {
      _applyFailure(error.message);
      return false;
    } on FormatException catch (error) {
      _applyFailure(error.message);
      return false;
    } catch (_) {
      _applyFailure(
        'No fue posible resincronizar '
        'la pregunta activa.',
      );

      return false;
    }
  }

  /// Vuelve a intentar la operación fallida.
  Future<bool> retry() async {
    final token = _sessionToken;

    if (token == null || token.isEmpty) {
      return false;
    }

    if (_descriptorCollection == null) {
      return load(sessionToken: token);
    }

    return _openAtIndex(index: _currentIndex, useCache: false);
  }

  Future<bool> _openAtIndex({
    required int index,
    required bool useCache,
  }) async {
    final token = _sessionToken;

    if (token == null ||
        token.isEmpty ||
        index < 0 ||
        index >= descriptors.length) {
      return false;
    }

    final descriptor = descriptors[index];

    final cached = _openedQuestions[descriptor.id];

    if (useCache && cached != null) {
      _status = TimedExamQuestionsStatus.openingQuestion;

      _errorMessage = null;
      _notify();

      try {
        final result = await openQuestion(
          sessionToken: token,
          questionId: descriptor.id,
        );

        if (_disposed) {
          return false;
        }

        if (result.question.id != descriptor.id) {
          throw const FormatException(
            'La pregunta abierta no '
            'corresponde al descriptor '
            'solicitado.',
          );
        }

        if (result.time.questionId != descriptor.id) {
          throw const FormatException(
            'El servidor no devolvió el plazo '
            'de la pregunta solicitada.',
          );
        }

        if (!result.time.hasOpenedQuestion) {
          throw const FormatException(
            'La pregunta solicitada no contiene '
            'un plazo de respuesta válido.',
          );
        }

        timerController.applyServerTime(result.time);

        if (!timerController.isTrackingQuestion(descriptor.id)) {
          throw const FormatException(
            'El temporizador no pudo asociarse '
            'con la pregunta solicitada.',
          );
        }

        _openedQuestions[descriptor.id] = result;

        _currentIndex = index;
        _openedQuestion = result;

        _status = timerController.isExpired || !result.canAnswer
            ? TimedExamQuestionsStatus.expired
            : TimedExamQuestionsStatus.ready;

        _errorMessage = null;
        _notify();

        return true;
      } on ApiException catch (error) {
        _applyFailure(error.message);
        return false;
      } on FormatException catch (error) {
        _applyFailure(error.message);
        return false;
      } catch (_) {
        _applyFailure(
          'No fue posible recuperar el plazo '
          'de la pregunta.',
        );

        return false;
      }
    }

    _status = TimedExamQuestionsStatus.openingQuestion;

    _errorMessage = null;
    _notify();

    try {
      final result = await openQuestion(
        sessionToken: token,
        questionId: descriptor.id,
      );

      if (_disposed) {
        return false;
      }

      if (result.question.id != descriptor.id) {
        throw const FormatException(
          'La pregunta abierta no '
          'corresponde al descriptor '
          'solicitado.',
        );
      }

      if (result.time.questionId != descriptor.id) {
        throw const FormatException(
          'El plazo recibido no corresponde '
          'a la pregunta abierta.',
        );
      }

      if (!result.time.hasOpenedQuestion) {
        throw const FormatException(
          'La pregunta abierta no contiene '
          'un plazo de respuesta válido.',
        );
      }

      /*
       * `open-question` ya devuelve servidor_ahora,
       * pregunta_fecha_limite y fecha_limite.
       *
       * No se llama inmediatamente a `/time`, porque eso podría devolver
       * un estado sin pregunta activa y sustituir el contador por el
       * tiempo global del intento.
       */
      timerController.applyServerTime(result.time);

      if (_disposed) {
        return false;
      }

      if (!timerController.isTrackingQuestion(descriptor.id)) {
        throw const FormatException(
          'El temporizador no pudo asociarse '
          'con la pregunta abierta.',
        );
      }

      _openedQuestions[descriptor.id] = result;

      _currentIndex = index;
      _openedQuestion = result;

      _status = timerController.isExpired || !result.canAnswer
          ? TimedExamQuestionsStatus.expired
          : TimedExamQuestionsStatus.ready;

      _errorMessage = null;
      _notify();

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
        'abrir la pregunta.',
      );

      return false;
    }
  }

  void _applyFailure(String message) {
    if (_disposed) {
      return;
    }

    _status = TimedExamQuestionsStatus.failure;

    _errorMessage = message;
    _notify();
  }

  void reset() {
    _sessionToken = null;

    _descriptorCollection = null;
    _openedQuestion = null;
    _openedQuestions.clear();

    _currentIndex = 0;

    _errorMessage = null;
    _isAdvancing = false;

    _status = TimedExamQuestionsStatus.initial;

    timerController.reset();
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
