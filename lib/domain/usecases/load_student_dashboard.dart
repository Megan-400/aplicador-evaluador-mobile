import '../entities/student_dashboard.dart';
import '../repositories/student_dashboard_repository.dart';

class LoadStudentDashboard {
  const LoadStudentDashboard({required this.repository});

  final StudentDashboardRepository repository;

  Future<StudentDashboard> call({required String accessCode}) {
    final normalized = accessCode.trim().toUpperCase();

    if (normalized.isEmpty) {
      throw const FormatException('Ingresa tu PIN personal.');
    }

    return repository.load(accessCode: normalized);
  }
}
