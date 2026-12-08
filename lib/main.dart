import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';

import 'presentation/screens/role_selection_screen.dart';

import 'data/datasources/remote/student_dashboard_remote_data_source.dart';
import 'data/repositories/student_dashboard_repository_impl.dart';
import 'domain/usecases/load_student_dashboard.dart';
import 'presentation/state/student_dashboard_controller.dart';

import 'data/datasources/remote/enrollment/student_enrollment_remote_data_source.dart';
import 'data/repositories/enrollment/student_enrollment_repository_impl.dart';
import 'domain/usecases/enrollment/create_student_enrollment.dart';
import 'presentation/screens/student/access/student_access_screen.dart';
import 'presentation/state/enrollment/student_enrollment_controller.dart';

import 'data/datasources/remote/attempts/student_exam_attempt_remote_data_source.dart';
import 'data/repositories/attempts/student_exam_attempt_repository_impl.dart';
import 'domain/usecases/attempts/start_student_exam_attempt.dart';
import 'presentation/state/attempts/start_exam_attempt_controller.dart';

import 'data/datasources/remote/questions/student_exam_questions_remote_data_source.dart';
import 'data/repositories/questions/student_exam_questions_repository_impl.dart';
import 'domain/usecases/questions/load_student_exam_questions.dart';
import 'presentation/state/questions/exam_questions_controller.dart';

import 'data/datasources/remote/questions/student_opened_question_remote_data_source.dart';
import 'data/datasources/remote/questions/student_question_descriptors_remote_data_source.dart';
import 'data/datasources/remote/questions/student_question_time_remote_data_source.dart';
import 'data/repositories/questions/student_opened_question_repository_impl.dart';
import 'data/repositories/questions/student_question_descriptors_repository_impl.dart';
import 'data/repositories/questions/student_question_time_repository_impl.dart';
import 'domain/usecases/questions/load_student_question_descriptors.dart';
import 'domain/usecases/questions/open_student_question.dart';
import 'domain/usecases/questions/synchronize_student_question_time.dart';
import 'presentation/state/questions/timed_exam_questions_controller.dart';
import 'presentation/state/timer/student_question_timer_controller.dart';

import 'data/datasources/remote/answers/student_answer_remote_data_source.dart';
import 'data/repositories/answers/student_answer_repository_impl.dart';
import 'domain/usecases/answers/save_student_answer.dart';
import 'presentation/state/answers/save_answers_controller.dart';

import 'data/datasources/remote/finish/student_finish_attempt_remote_data_source.dart';
import 'data/repositories/finish/student_finish_attempt_repository_impl.dart';
import 'domain/usecases/finish/finish_student_exam_attempt.dart';
import 'presentation/state/finish/finish_exam_attempt_controller.dart';

import 'data/datasources/local/teacher_session_storage.dart';
import 'domain/repositories/teacher/auth_repository.dart';
import 'domain/repositories/teacher/exams_repository.dart';
import 'domain/repositories/teacher/groups_repository.dart';
import 'domain/usecases/teacher/get_teacher_summary.dart';
import 'domain/repositories/teacher/results_repository.dart';
import 'presentation/navigation/teacher_root.dart';

import 'presentation/navigation/student_app_shell.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({
    this.teacherAuthRepository,
    this.teacherGroupsRepository,
    this.teacherExamsRepository,
    this.teacherResultsRepository,
    this.teacherSummary,
    super.key,
  });

  final AuthRepository? teacherAuthRepository;
  final GroupsRepository? teacherGroupsRepository;
  final ExamsRepository? teacherExamsRepository;
  final ResultsRepository? teacherResultsRepository;
  final GetTeacherSummary? teacherSummary;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Dashboard.
  late final StudentDashboardRemoteDataSource _remoteDataSource;
  late final StudentDashboardController _controller;

  // Inscripción.
  late final StudentEnrollmentRemoteDataSource _enrollmentRemoteDataSource;
  late final StudentEnrollmentController _enrollmentController;

  late final CreateStudentEnrollment _createEnrollment;

  // Inicio del intento.
  late final StudentExamAttemptRemoteDataSource _attemptRemoteDataSource;
  late final StartExamAttemptController _startAttemptController;

  // Preguntas v1.
  late final StudentExamQuestionsRemoteDataSource _questionsRemoteDataSource;
  late final ExamQuestionsController _questionsController;

  // Preguntas temporizadas v2.
  late final StudentQuestionDescriptorsRemoteDataSource
  _questionDescriptorsRemoteDataSource;
  late final StudentOpenedQuestionRemoteDataSource
  _openedQuestionRemoteDataSource;
  late final StudentQuestionTimeRemoteDataSource _questionTimeRemoteDataSource;
  late final StudentQuestionTimerController _questionTimerController;
  late final TimedExamQuestionsController _timedQuestionsController;

  // Respuestas v1.
  late final StudentAnswerRemoteDataSource _answerRemoteDataSource;
  late final SaveAnswersController _saveAnswersController;

  // Respuestas temporizadas v2.
  late final StudentAnswerRemoteDataSource _timedAnswerRemoteDataSource;
  late final SaveAnswersController _timedSaveAnswersController;

  // Entrega v1.
  late final StudentFinishAttemptRemoteDataSource _finishRemoteDataSource;
  late final FinishExamAttemptController _finishAttemptController;

  // Entrega temporizada v2.
  late final StudentFinishAttemptRemoteDataSource _timedFinishRemoteDataSource;
  late final FinishExamAttemptController _timedFinishAttemptController;

  late final TeacherSessionStorage _teacherStorage;

  @override
  void initState() {
    super.initState();

    _initializeDashboard();
    _initializeEnrollment();
    _initializeAttemptStart();
    _initializeLegacyQuestions();
    _initializeTimedQuestions();
    _initializeLegacyAnswers();
    _initializeTimedAnswers();
    _initializeLegacyFinish();
    _initializeTimedFinish();
    _teacherStorage = SecureTeacherSessionStorage();
  }

  void _initializeDashboard() {
    _remoteDataSource = StudentDashboardRemoteDataSource();

    final repository = StudentDashboardRepositoryImpl(
      remoteDataSource: _remoteDataSource,
    );

    _controller = StudentDashboardController(
      loadDashboard: LoadStudentDashboard(repository: repository),
    );
  }

  void _initializeEnrollment() {
    _enrollmentRemoteDataSource = StudentEnrollmentRemoteDataSource();

    final repository = StudentEnrollmentRepositoryImpl(
      remoteDataSource: _enrollmentRemoteDataSource,
    );

    _createEnrollment = CreateStudentEnrollment(repository: repository);

    _enrollmentController = StudentEnrollmentController(
      createEnrollment: _createEnrollment,
    );
  }

  void _initializeAttemptStart() {
    _attemptRemoteDataSource = StudentExamAttemptRemoteDataSource();

    final repository = StudentExamAttemptRepositoryImpl(
      remoteDataSource: _attemptRemoteDataSource,
    );

    _startAttemptController = StartExamAttemptController(
      startAttempt: StartStudentExamAttempt(repository: repository),
    );
  }

  void _initializeLegacyQuestions() {
    _questionsRemoteDataSource = StudentExamQuestionsRemoteDataSource();

    final repository = StudentExamQuestionsRepositoryImpl(
      remoteDataSource: _questionsRemoteDataSource,
    );

    _questionsController = ExamQuestionsController(
      loadQuestions: LoadStudentExamQuestions(repository: repository),
    );
  }

  void _initializeTimedQuestions() {
    _questionDescriptorsRemoteDataSource =
        StudentQuestionDescriptorsRemoteDataSource();

    final descriptorsRepository = StudentQuestionDescriptorsRepositoryImpl(
      remoteDataSource: _questionDescriptorsRemoteDataSource,
    );

    _openedQuestionRemoteDataSource = StudentOpenedQuestionRemoteDataSource();

    final openedQuestionRepository = StudentOpenedQuestionRepositoryImpl(
      remoteDataSource: _openedQuestionRemoteDataSource,
    );

    _questionTimeRemoteDataSource = StudentQuestionTimeRemoteDataSource();

    final questionTimeRepository = StudentQuestionTimeRepositoryImpl(
      remoteDataSource: _questionTimeRemoteDataSource,
    );

    _questionTimerController = StudentQuestionTimerController(
      synchronizeTime: SynchronizeStudentQuestionTime(
        repository: questionTimeRepository,
      ),
    );

    _timedQuestionsController = TimedExamQuestionsController(
      loadDescriptors: LoadStudentQuestionDescriptors(
        repository: descriptorsRepository,
      ),
      openQuestion: OpenStudentQuestion(repository: openedQuestionRepository),
      timerController: _questionTimerController,
    );
  }

  void _initializeLegacyAnswers() {
    _answerRemoteDataSource = StudentAnswerRemoteDataSource();

    final repository = StudentAnswerRepositoryImpl(
      remoteDataSource: _answerRemoteDataSource,
    );

    _saveAnswersController = SaveAnswersController(
      saveAnswer: SaveStudentAnswer(repository: repository),
    );
  }

  void _initializeTimedAnswers() {
    _timedAnswerRemoteDataSource = StudentAnswerRemoteDataSource(
      useTimedContract: true,
    );

    final repository = StudentAnswerRepositoryImpl(
      remoteDataSource: _timedAnswerRemoteDataSource,
    );

    _timedSaveAnswersController = SaveAnswersController(
      saveAnswer: SaveStudentAnswer(repository: repository),
    );
  }

  void _initializeLegacyFinish() {
    _finishRemoteDataSource = StudentFinishAttemptRemoteDataSource();

    final repository = StudentFinishAttemptRepositoryImpl(
      remoteDataSource: _finishRemoteDataSource,
    );

    _finishAttemptController = FinishExamAttemptController(
      finishAttempt: FinishStudentExamAttempt(repository: repository),
    );
  }

  void _initializeTimedFinish() {
    _timedFinishRemoteDataSource = StudentFinishAttemptRemoteDataSource(
      useTimedContract: true,
    );

    final repository = StudentFinishAttemptRepositoryImpl(
      remoteDataSource: _timedFinishRemoteDataSource,
    );

    _timedFinishAttemptController = FinishExamAttemptController(
      finishAttempt: FinishStudentExamAttempt(repository: repository),
    );
  }

  void _resetSessionControllers() {
    _enrollmentController.reset();

    _finishAttemptController.reset();
    _timedFinishAttemptController.reset();

    _saveAnswersController.reset();
    _timedSaveAnswersController.reset();

    _questionsController.reset();
    _timedQuestionsController.reset();

    _startAttemptController.reset();
  }

  Future<void> _clearTeacherSession() async {
    await _teacherStorage.clear();
  }

  void _clearStudentSession() {
    _resetSessionControllers();
    _controller.signOut();
  }

  @override
  void dispose() {
    // Controladores.
    _enrollmentController.dispose();
    _finishAttemptController.dispose();
    _timedFinishAttemptController.dispose();
    _saveAnswersController.dispose();
    _timedSaveAnswersController.dispose();
    _timedQuestionsController.dispose();
    _questionTimerController.dispose();
    _questionsController.dispose();
    _startAttemptController.dispose();
    _controller.dispose();

    // Fuentes remotas.
    _enrollmentRemoteDataSource.close();
    _finishRemoteDataSource.close();
    _timedFinishRemoteDataSource.close();
    _answerRemoteDataSource.close();
    _timedAnswerRemoteDataSource.close();
    _questionTimeRemoteDataSource.close();
    _openedQuestionRemoteDataSource.close();
    _questionDescriptorsRemoteDataSource.close();
    _questionsRemoteDataSource.close();
    _attemptRemoteDataSource.close();
    _remoteDataSource.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplicador/Evaluador de Exámenes',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final dashboard = _controller.dashboard;
          final credentials = _controller.credentials;

          if (dashboard == null || credentials == null) {
            return RoleSelectionScreen(
              onStudentTap: () async {
                await _clearTeacherSession();
                if (!context.mounted) return;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StudentAccessScreen(
                      controller: _controller,
                      enrollmentController: _enrollmentController,
                    ),
                  ),
                );
              },
              onTeacherTap: () {
                _clearStudentSession();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TeacherRoot(
                      authRepository: widget.teacherAuthRepository,
                      groupsRepository: widget.teacherGroupsRepository,
                      examsRepository: widget.teacherExamsRepository,
                      resultsRepository: widget.teacherResultsRepository,
                      getTeacherSummary: widget.teacherSummary,
                    ),
                  ),
                );
              },
            );
          }

          return StudentAppShell(
            dashboard: dashboard,
            credentials: credentials,
            createEnrollment: _createEnrollment,
            // Inicio del intento.
            startAttemptController: _startAttemptController,
            // Preguntas v1 y v2.
            questionsController: _questionsController,
            timedQuestionsController: _timedQuestionsController,
            // Respuestas v1 y v2.
            saveAnswersController: _saveAnswersController,
            timedSaveAnswersController: _timedSaveAnswersController,
            // Entrega v1 y v2.
            finishAttemptController: _finishAttemptController,
            timedFinishAttemptController: _timedFinishAttemptController,

            onRefreshDashboard: _controller.refresh,
            isRefreshingDashboard: _controller.isLoading,
            dashboardErrorMessage: () => _controller.errorMessage,
            onSignOut: () {
              _resetSessionControllers();
              _controller.signOut();
            },
          );
        },
      ),
    );
  }
}
