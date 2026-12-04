import '../../entities/enrollment/student_enrollment.dart';
import '../../repositories/enrollment/student_enrollment_repository.dart';

class CreateStudentEnrollment {
  const CreateStudentEnrollment({required this.repository});

  static final RegExp _folioPattern = RegExp(r'^[A-Za-z0-9]{4,20}$');
  static final RegExp _accessCodePattern = RegExp(r'^[A-Z]{4}[0-9]{2}$');

  static const int minimumNameLength = 2;
  static const int maximumNameLength = 150;

  final StudentEnrollmentRepository repository;

  Future<StudentEnrollment> call({
    required String groupFolio,
    required String studentName,
    String? accessCode,
  }) {
    final normalizedFolio = groupFolio.trim().toUpperCase();
    final normalizedName = studentName.trim().replaceAll(RegExp(r'\s+'), ' ');

    if (!_folioPattern.hasMatch(normalizedFolio)) {
      throw const FormatException(
        'El folio debe contener entre 4 y 20 letras o números.',
      );
    }

    final normalizedAccessCode = accessCode?.trim().toUpperCase();
    final isReentry =
        normalizedAccessCode != null && normalizedAccessCode.isNotEmpty;

    if (isReentry && !_accessCodePattern.hasMatch(normalizedAccessCode)) {
      throw const FormatException(
        'El código personal no tiene un formato válido.',
      );
    }

    if (!isReentry) {
      if (normalizedName.length < minimumNameLength) {
        throw const FormatException('Escribe tu nombre completo.');
      }
      if (normalizedName.length > maximumNameLength) {
        throw const FormatException(
          'El nombre no puede superar 150 caracteres.',
        );
      }
    }

    return repository.create(
      groupFolio: normalizedFolio,
      studentName: normalizedName,
      accessCode: isReentry ? normalizedAccessCode : null,
    );
  }
}
