import 'package:aplicador_evaluador_mobile/domain/entities/teacher/exam.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/group.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/exams_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/groups_repository.dart';
import 'package:aplicador_evaluador_mobile/domain/usecases/teacher/get_teacher_summary.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGroups implements GroupsRepository {
  _FakeGroups(this._groups);
  final List<Group> _groups;

  @override
  Future<List<Group>> getGroups() async => _groups;
}

class _FakeExams implements ExamsRepository {
  _FakeExams(this._exams);
  final List<Exam> _exams;

  @override
  Future<List<Exam>> getExams({int? groupId}) async => _exams;
}

void main() {
  final now = DateTime.now();

  test('cuenta grupos, exámenes y detecta próximo cierre', () async {
    final groups = [
      const Group(id: 1, subject: 'POO', folio: 'A', isActive: true),
      const Group(id: 2, subject: 'C++', folio: 'B', isActive: false),
    ];

    final exams = [
      Exam(
        id: 10,
        groupId: 1,
        name: 'POO EXAM',
        opensAt: now,
        closesAt: now.add(const Duration(hours: 1)),
        order: 'aleatorio',
        scale: '0-10',
        platform: 'ambas',
        isPublished: true,
        resultVisibility: 'final',
      ),
      Exam(
        id: 11,
        groupId: 2,
        name: 'Borrador',
        opensAt: null,
        closesAt: null,
        order: 'fijo',
        scale: '0-100',
        platform: 'web',
        isPublished: false,
        resultVisibility: 'oculto',
      ),
      Exam(
        id: 12,
        groupId: 1,
        name: 'Cerrado',
        opensAt: now.subtract(const Duration(days: 3)),
        closesAt: now.subtract(const Duration(days: 1)),
        order: 'fijo',
        scale: '0-100',
        platform: 'web',
        isPublished: true,
        resultVisibility: 'final',
      ),
    ];

    final useCase = GetTeacherSummary(
      groupsRepository: _FakeGroups(groups),
      examsRepository: _FakeExams(exams),
    );

    final summary = await useCase();

    expect(summary.totalGroups, 2);
    expect(summary.activeGroups, 1);
    expect(summary.draftExams, 1);
    expect(summary.publishedExams, 1);
    expect(summary.closedExams, 1);
    expect(summary.awaitingGrading, isNull); // pendiente HU-MOV-021
    expect(summary.nextClosingExam?.name, 'POO EXAM');
    expect(summary.nextClosingSubject, 'POO');
  });

  test('sin exámenes, nextClosingExam es null', () async {
    final useCase = GetTeacherSummary(
      groupsRepository: _FakeGroups([
        const Group(id: 1, subject: 'X', folio: 'A', isActive: true),
      ]),
      examsRepository: _FakeExams([]),
    );

    final summary = await useCase();

    expect(summary.nextClosingExam, isNull);
    expect(summary.nextClosingSubject, isNull);
  });
}
