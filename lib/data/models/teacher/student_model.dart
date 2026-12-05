import '../../../core/utils/date_format.dart';
import '../../../domain/entities/teacher/student.dart';

class StudentModel extends Student {
  const StudentModel({
    required super.id,
    required super.name,
    required super.joinedAt,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: (json['id'] as num).toInt(),
      name: (json['nombre'] as String?) ?? '',
      joinedAt: parseApiDate(json['fecha_union']),
    );
  }
}
