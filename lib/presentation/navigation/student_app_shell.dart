import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/entities/student_dashboard.dart';
import '../../domain/entities/student_exam_summary.dart';
import '../../domain/entities/student_session_credentials.dart';
import '../screens/student/attempt/timed_student_exam_attempt_screen.dart';
import '../screens/student/exams/detail/student_exam_detail_screen.dart';
import '../screens/student/exams/student_exams_screen.dart';
import '../screens/student/grades/student_grades_screen.dart';
import '../screens/student/groups/student_groups_screen.dart';
import '../screens/student/home/student_home_screen.dart';
import '../screens/student/profile/student_profile_screen.dart';
import '../selectors/student_exam_selectors.dart';
import '../state/answers/save_answers_controller.dart';
import '../state/attempts/start_exam_attempt_controller.dart';
import '../state/finish/finish_exam_attempt_controller.dart';
import '../state/questions/exam_questions_controller.dart';
import '../state/questions/timed_exam_questions_controller.dart';
import '../../core/network/api_exception.dart';
import '../../domain/usecases/enrollment/create_student_enrollment.dart';
import '../screens/student/groups/join/join_group_code.dart';

/// Contenedor principal de navegación del portal móvil del alumno.
/// [IndexedStack] conserva el estado básico de cada pantalla cuando el
/// alumno cambia de destino.
class StudentAppShell extends StatefulWidget {
  const StudentAppShell({
    required this.dashboard,
    required this.credentials,
    required this.createEnrollment,
    required this.startAttemptController,
    required this.questionsController,
    required this.timedQuestionsController,
    required this.saveAnswersController,
    required this.timedSaveAnswersController,
    required this.finishAttemptController,
    required this.timedFinishAttemptController,
    required this.onRefreshDashboard,
    this.isRefreshingDashboard = false,
    required this.dashboardErrorMessage,
    required this.onSignOut,
    super.key,
  });

  final StudentDashboard dashboard;
  final StudentSessionCredentials credentials;
  final CreateStudentEnrollment createEnrollment;
  final StartExamAttemptController startAttemptController;

  /// Controlador del flujo de preguntas v1.
  ///
  /// Se conserva durante la transición al contrato temporizado.
  final ExamQuestionsController questionsController;

  /// Controlador del flujo protegido de preguntas v2.
  final TimedExamQuestionsController timedQuestionsController;

  /// Controlador de respuestas v1.
  final SaveAnswersController saveAnswersController;

  /// Controlador de respuestas temporizadas v2.
  final SaveAnswersController timedSaveAnswersController;

  /// Controlador de entrega v1.
  final FinishExamAttemptController finishAttemptController;

  /// Controlador de entrega temporizada v2.
  final FinishExamAttemptController timedFinishAttemptController;

  final Future<bool> Function() onRefreshDashboard;
  final bool isRefreshingDashboard;

  final String? Function() dashboardErrorMessage;

  final VoidCallback onSignOut;

  @override
  State<StudentAppShell> createState() {
    return _StudentAppShellState();
  }
}

class _StudentAppShellState extends State<StudentAppShell>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;

  Timer? _proximityTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateProximityTimer();
  }

  @override
  void didUpdateWidget(StudentAppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateProximityTimer();
  }

  @override
  void dispose() {
    _proximityTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshForDestination(_selectedIndex);
    }
  }

  void _updateProximityTimer() {
    final hasUpcoming = widget.dashboard.exams.any(
      (exam) => exam.status == StudentExamStatus.upcoming,
    );

    if (!hasUpcoming) {
      _proximityTimer?.cancel();
      _proximityTimer = null;
      return;
    }

    if (_proximityTimer != null) {
      return;
    }

    _proximityTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      unawaited(widget.onRefreshDashboard());
    });
  }

  void _selectDestination(int index) {
    if (index == 1 || (index == 2 && index != _selectedIndex)) {
      _refreshForDestination(index);
    }

    if (index == _selectedIndex) {
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  void _refreshForDestination(int index) {
    if (widget.isRefreshingDashboard) return;
    if (index == 2) {
      unawaited(_refreshDashboardWithFeedback(notifySuccess: false));
    } else {
      unawaited(widget.onRefreshDashboard());
    }
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          return StudentProfileScreen(
            dashboard: widget.dashboard,
            onSignOut: _requestSignOut,
          );
        },
      ),
    );
  }

  Future<void> _requestSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cerrar sesión'),
          content: const Text(
            'Tendrás que ingresar nuevamente '
            'tu folio y código personal para '
            'acceder.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              key: const Key('confirm-student-sign-out-button'),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final navigator = Navigator.of(context);

    navigator.popUntil((route) => route.isFirst);

    widget.onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final pendingExamCount = widget.dashboard.exams.where((exam) {
      return exam.status == StudentExamStatus.available ||
          exam.status == StudentExamStatus.upcoming;
    }).length;

    final completedExamCount = widget.dashboard.grades.length;

    final registeredGroupCount = widget.dashboard.groups.length;

    final upcomingExams = StudentExamSelectors.upcoming(
      widget.dashboard.exams,
      limit: 3,
    );

    final destinations = <Widget>[
      StudentHomeScreen(
        studentName: widget.dashboard.student.name,
        pendingExamCount: pendingExamCount,
        completedExamCount: completedExamCount,
        registeredGroupCount: registeredGroupCount,
        upcomingExams: upcomingExams,
        onOpenExam: _openExamDetail,
        onOpenExams: () {
          _selectDestination(1);
        },
        onOpenGrades: () {
          _selectDestination(2);
        },
        onOpenGroups: () {
          _selectDestination(3);
        },
        onOpenProfile: _openProfile,
      ),
      StudentExamsScreen(
        exams: widget.dashboard.exams,
        onOpenExam: _openExamDetail,
      ),
      StudentGradesScreen(
        grades: widget.dashboard.grades,
        onRefresh: widget.isRefreshingDashboard
            ? null
            : _refreshDashboardWithFeedback,
      ),
      StudentGroupsScreen(
        groups: widget.dashboard.groups,
        onSubmitJoin: _handleJoinGroup,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: destinations),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectDestination,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Exámenes',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Calificaciones',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Mis grupos',
          ),
        ],
      ),
    );
  }

  Future<void> _openExamDetail(StudentExamSummary exam) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (detailContext) {
          return StudentExamDetailScreen(
            exam: exam,
            grades: widget.dashboard.grades
                .where((grade) => grade.examId == exam.id)
                .toList(growable: false),
            onOpenGrades: () {
              Navigator.of(detailContext).pop();
              _selectDestination(2);
            },
            startErrorMessage: () {
              return widget.startAttemptController.errorMessage;
            },
            onStartExam: (_) async {
              final examId = int.tryParse(exam.id);

              if (examId == null) {
                return false;
              }

              final navigator = Navigator.of(detailContext);

              final started = await widget.startAttemptController.start(
                accessCode: widget.credentials.accessCode,
                examId: examId,
              );

              if (!started || !mounted || !navigator.mounted) {
                return false;
              }

              final attempt = widget.startAttemptController.attempt;

              if (attempt == null) {
                return false;
              }

              _resetTimedAttemptControllers();

              final delivered = await navigator.pushReplacement<bool, void>(
                MaterialPageRoute<bool>(
                  builder: (attemptContext) {
                    return TimedStudentExamAttemptScreen(
                      exam: exam,
                      attempt: attempt,
                      questionsController: widget.timedQuestionsController,
                      saveAnswersController: widget.timedSaveAnswersController,
                      onReviewRequested: () async {
                        await _reviewAndFinishTimedAttempt(
                          attemptContext: attemptContext,
                          sessionToken: attempt.sessionToken,
                        );
                      },
                    );
                  },
                ),
              );

              if (delivered != true) {
                return true;
              }

              _resetTimedAttemptControllers();
              widget.startAttemptController.reset();

              final refreshed = await widget.onRefreshDashboard();

              if (!mounted) {
                return true;
              }

              if (refreshed) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'El examen fue entregado '
                      'y el portal se actualizó.',
                    ),
                  ),
                );

                return true;
              }

              final refreshError = widget.dashboardErrorMessage();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    refreshError ??
                        'El examen fue entregado, '
                            'pero no fue posible '
                            'actualizar el portal.',
                  ),
                  action: SnackBarAction(
                    label: 'Actualizar',
                    onPressed: () {
                      _refreshDashboardWithFeedback();
                    },
                  ),
                ),
              );

              return true;
            },
          );
        },
      ),
    );
  }

  void _resetTimedAttemptControllers() {
    widget.timedQuestionsController.reset();
    widget.timedSaveAnswersController.reset();
    widget.timedFinishAttemptController.reset();
  }

  Future<void> _refreshDashboardWithFeedback({
    bool notifySuccess = true,
  }) async {
    final refreshed = await widget.onRefreshDashboard();

    if (!mounted || (refreshed && !notifySuccess)) {
      return;
    }

    final message = refreshed
        ? 'El portal se actualizó correctamente.'
        : widget.dashboardErrorMessage() ??
              'No fue posible actualizar el portal.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: refreshed
            ? null
            : SnackBarAction(
                label: 'Reintentar',
                onPressed: () {
                  _refreshDashboardWithFeedback();
                },
              ),
      ),
    );
  }

  Future<bool> _reviewAndFinishTimedAttempt({
    required BuildContext attemptContext,
    required String sessionToken,
  }) async {
    final questionsController = widget.timedQuestionsController;

    final saveAnswersController = widget.timedSaveAnswersController;

    final finishAttemptController = widget.timedFinishAttemptController;

    final total = questionsController.totalQuestions;

    final answered = questionsController.descriptors.where((descriptor) {
      final state = saveAnswersController.stateFor(descriptor.id);

      return state.savedAnswer.trim().isNotEmpty;
    }).length;

    final unanswered = total - answered;

    final shouldFinish = await showModalBottomSheet<bool>(
      context: attemptContext,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (bottomSheetContext) {
        return AnimatedBuilder(
          animation: Listenable.merge([
            saveAnswersController,
            finishAttemptController,
          ]),
          builder: (context, child) {
            final canFinish =
                !finishAttemptController.isLoading &&
                !saveAnswersController.isSavingAny &&
                !saveAnswersController.hasPendingAnswers;

            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Revisión del intento',
                    style: Theme.of(bottomSheetContext).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$answered de $total preguntas '
                    'tienen una respuesta '
                    'confirmada.',
                  ),
                  const SizedBox(height: 16),
                  if (unanswered > 0)
                    Text(
                      'Quedan $unanswered preguntas '
                      'sin respuesta confirmada.',
                    )
                  else
                    const Text(
                      'Todas las preguntas tienen '
                      'una respuesta confirmada.',
                    ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    key: const Key('finish-timed-exam-button'),
                    onPressed: canFinish
                        ? () {
                            Navigator.of(bottomSheetContext).pop(true);
                          }
                        : null,
                    icon: finishAttemptController.isLoading
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined),
                    label: const Text('Entregar examen'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(bottomSheetContext).pop(false);
                    },
                    child: const Text('Cerrar revisión'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (shouldFinish != true || !attemptContext.mounted) {
      return false;
    }

    final confirmed = await showDialog<bool>(
      context: attemptContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Entregar examen'),
          content: Text(
            unanswered > 0
                ? 'Quedan $unanswered preguntas '
                      'sin respuesta confirmada. '
                      'Después de entregar no '
                      'podrás modificar el examen.'
                : 'Después de entregar no '
                      'podrás modificar el examen.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton.icon(
              key: const Key('confirm-finish-timed-exam-button'),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              icon: const Icon(Icons.send_outlined),
              label: const Text('Entregar definitivamente'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !attemptContext.mounted) {
      return false;
    }

    final finished = await finishAttemptController.finish(
      sessionToken: sessionToken,
    );

    if (!attemptContext.mounted) {
      return false;
    }

    if (!finished) {
      ScaffoldMessenger.of(attemptContext).showSnackBar(
        SnackBar(
          content: Text(
            finishAttemptController.errorMessage ??
                'No fue posible entregar '
                    'el examen.',
          ),
        ),
      );

      return false;
    }

    final result = finishAttemptController.finishedAttempt;

    if (result == null) {
      return false;
    }

    await showDialog<void>(
      context: attemptContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        final submittedAt = result.submittedAt.toLocal();

        final day = submittedAt.day.toString().padLeft(2, '0');

        final month = submittedAt.month.toString().padLeft(2, '0');

        final hour = submittedAt.hour.toString().padLeft(2, '0');

        final minute = submittedAt.minute.toString().padLeft(2, '0');

        return AlertDialog(
          icon: const Icon(Icons.check_circle_outline, size: 48),
          title: const Text('Examen entregado correctamente'),
          content: Text(
            'Fecha de entrega:\n'
            '$day/$month/${submittedAt.year} '
            '$hour:$minute\n\n'
            'Tu resultado puede permanecer '
            'en revisión hasta que el docente '
            'termine la calificación.',
          ),
          actions: [
            ElevatedButton(
              key: const Key('finish-timed-exam-return-button'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Volver al portal'),
            ),
          ],
        );
      },
    );

    if (!attemptContext.mounted) {
      return false;
    }

    Navigator.of(attemptContext).pop(true);

    return true;
  }

  Future<JoinGroupResult> _handleJoinGroup(String code) async {
    try {
      await widget.createEnrollment(
        groupFolio: code,
        studentName: widget.dashboard.student.name,
        accessCode: widget.credentials.accessCode,
      );

      await widget.onRefreshDashboard();

      return const JoinGroupResult(
        status: JoinGroupResultStatus.success,
        message: 'Te uniste al grupo exitosamente.',
      );
    } on ApiException catch (error) {
      return JoinGroupResult(
        status: _mapJoinStatus(error.type),
        message: error.message,
      );
    } on FormatException catch (error) {
      return JoinGroupResult(
        status: JoinGroupResultStatus.invalidCode,
        message: error.message,
      );
    }
  }

  JoinGroupResultStatus _mapJoinStatus(ApiFailureType type) {
    return switch (type) {
      ApiFailureType.invalidCredentials ||
      ApiFailureType.validation => JoinGroupResultStatus.invalidCode,
      ApiFailureType.groupUnavailable => JoinGroupResultStatus.expiredCode,
      _ => JoinGroupResultStatus.connectionError,
    };
  }
}
