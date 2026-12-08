import '../../../core/utils/date_format.dart';
import '../../../domain/entities/teacher/group.dart';

class GroupModel extends Group {
  const GroupModel({
    required super.id,
    required super.subject,
    required super.folio,
    required super.isActive,
    super.endDate,
    super.minimumEndDate,
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final materia = json['materia'];
    final folio = json['folio_codigo'];
    final activo = json['activo'];
    if (id is! num ||
        materia is! String ||
        folio is! String ||
        activo == null) {
      throw const FormatException(
        'Los datos del grupo no tienen un formato válido.',
      );
    }
    return GroupModel(
      id: id.toInt(),
      subject: materia,
      folio: folio,
      isActive:
          activo == true || activo == 1 || activo == 't' || activo == 'true',
      endDate: parseApiCalendarDate(json['fecha_fin']),
      minimumEndDate: parseApiCalendarDate(json['fecha_fin_minima']),
    );
  }
}
