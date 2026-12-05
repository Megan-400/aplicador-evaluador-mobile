import '../../entities/teacher/exam.dart';
import '../../entities/teacher/teacher_summary.dart';
import '../../repositories/teacher/exams_repository.dart';
import '../../repositories/teacher/groups_repository.dart';

class GetTeacherSummary {
  const GetTeacherSummary({
    required GroupsRepository groupsRepository,
    required ExamsRepository examsRepository,
  }) : _groups = groupsRepository,
       _exams = examsRepository;

  final GroupsRepository _groups;
  final ExamsRepository _exams;

  Future<TeacherSummary> call() async {
    final grupos = await _groups.getGroups();
    final examenes = await _exams.getExams();

    final borradores = _conEstado(examenes, ExamStatus.draft);
    final publicados = _conEstado(examenes, ExamStatus.published);
    final cerrados = _conEstado(examenes, ExamStatus.closed);

    final proximo = _proximoCierre(publicados);
    final materia = proximo == null
        ? null
        : grupos
              .where((grupo) => grupo.id == proximo.groupId)
              .map((grupo) => grupo.subject)
              .firstOrNull;

    return TeacherSummary(
      totalGroups: grupos.length,
      activeGroups: grupos.where((grupo) => grupo.isActive).length,
      draftExams: borradores.length,
      publishedExams: publicados.length,
      closedExams: cerrados.length,
      awaitingGrading: null, // HU-MOV-021
      nextClosingExam: proximo,
      nextClosingSubject: materia,
    );
  }

  List<Exam> _conEstado(List<Exam> examenes, ExamStatus estado) {
    return examenes.where((examen) => examen.status == estado).toList();
  }

  Exam? _proximoCierre(List<Exam> publicados) {
    final conFecha = publicados.where((e) => e.closesAt != null).toList();
    if (conFecha.isEmpty) return null;
    conFecha.sort((a, b) => a.closesAt!.compareTo(b.closesAt!));
    return conFecha.first;
  }
}
