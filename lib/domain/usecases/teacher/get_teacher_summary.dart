import '../../../core/network/api_exception.dart';
import '../../entities/teacher/exam.dart';
import '../../entities/teacher/exam_results.dart';
import '../../entities/teacher/teacher_summary.dart';
import '../../repositories/teacher/exams_repository.dart';
import '../../repositories/teacher/groups_repository.dart';
import '../../repositories/teacher/results_repository.dart';

class GetTeacherSummary {
  const GetTeacherSummary({
    required GroupsRepository groupsRepository,
    required ExamsRepository examsRepository,
    required ResultsRepository resultsRepository,
  }) : _groups = groupsRepository,
       _exams = examsRepository,
       _results = resultsRepository;

  final GroupsRepository _groups;
  final ExamsRepository _exams;
  final ResultsRepository _results;

  Future<TeacherSummary> call() async {
    final grupos = await _groups.getGroups();
    final examenes = await _exams.getExams();

    final borradores = _conEstado(examenes, ExamStatus.draft);
    final publicados = _conEstado(examenes, ExamStatus.published);
    final cerrados = _conEstado(examenes, ExamStatus.closed);

    final porCalificar = await _contarPorCalificar([
      ...publicados,
      ...cerrados,
    ]);

    final proximo = _proximoCierre(publicados);
    final materia = proximo == null
        ? null
        : grupos
              .where((grupo) => grupo.id == proximo.groupId)
              .map((grupo) => grupo.subject)
              .firstOrNull;

    return TeacherSummary(
      totalGroups: grupos.length,
      activeGroups: grupos.where((g) => g.isActive).length,
      draftExams: borradores.length,
      publishedExams: publicados.length,
      closedExams: cerrados.length,
      awaitingGrading: porCalificar,
      nextClosingExam: proximo,
      nextClosingSubject: materia,
    );
  }

  List<Exam> _conEstado(List<Exam> examenes, ExamStatus estado) {
    return examenes.where((e) => e.status == estado).toList();
  }

  Future<int?> _contarPorCalificar(List<Exam> examenes) async {
    try {
      final resultados = await Future.wait<ExamResults>([
        for (final examen in examenes) _results.getExamResults(examen.id),
      ]);

      return resultados.fold<int>(0, (suma, r) => suma + r.awaitingGrading);
    } on ApiException {
      return null;
    }
  }

  Exam? _proximoCierre(List<Exam> publicados) {
    final conFecha = publicados.where((e) => e.closesAt != null).toList();
    if (conFecha.isEmpty) return null;
    conFecha.sort((a, b) => a.closesAt!.compareTo(b.closesAt!));
    return conFecha.first;
  }
}
