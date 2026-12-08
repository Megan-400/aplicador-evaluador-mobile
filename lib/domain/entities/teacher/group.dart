/// Grupo (materia) de un docente.
class Group {
  const Group({
    required this.id,
    required this.subject,
    required this.folio,
    required this.isActive,
    this.endDate,
    this.minimumEndDate,
  });

  final int id;
  final String subject;
  final String folio;
  final bool isActive;

  /// Último día inclusivo del curso. Solo se usan año, mes y día.
  final DateTime? endDate;

  /// Día actual en el calendario del docente, cuando lo proporciona la API.
  final DateTime? minimumEndDate;
}
