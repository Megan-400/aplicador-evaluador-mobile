import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../domain/entities/student_dashboard.dart';
import '../../domain/entities/student_session_credentials.dart';
import '../../domain/usecases/load_student_dashboard.dart';

enum StudentDashboardStatus { initial, loading, success, failure }

class StudentDashboardController extends ChangeNotifier {
  StudentDashboardController({required this.loadDashboard});

  final LoadStudentDashboard loadDashboard;

  StudentDashboardStatus _status = StudentDashboardStatus.initial;
  StudentDashboard? _dashboard;
  String? _errorMessage;

  StudentDashboardStatus get status => _status;
  StudentDashboard? get dashboard => _dashboard;
  String? get errorMessage => _errorMessage;

  bool get isLoading => _status == StudentDashboardStatus.loading;

  StudentSessionCredentials? _credentials;

  StudentSessionCredentials? get credentials => _credentials;

  Future<bool> signIn({required String accessCode}) async {
    _status = StudentDashboardStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _dashboard = await loadDashboard(accessCode: accessCode);

      _credentials = StudentSessionCredentials(
        accessCode: accessCode.trim().toUpperCase(),
      );

      _status = StudentDashboardStatus.success;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _dashboard = null;
      _status = StudentDashboardStatus.failure;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _dashboard = null;
      _status = StudentDashboardStatus.failure;
      _errorMessage = 'Ocurrió un error inesperado. Inténtalo nuevamente.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> refresh() async {
    final credentials = _credentials;
    if (credentials == null || isLoading) return false;

    _status = StudentDashboardStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final refreshed = await loadDashboard(accessCode: credentials.accessCode);
      _dashboard = refreshed;
      _status = StudentDashboardStatus.success;
      _errorMessage = null;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _status = StudentDashboardStatus.success;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _status = StudentDashboardStatus.success;
      _errorMessage = 'No fue posible actualizar el portal.';
      notifyListeners();
      return false;
    }
  }

  /// Reemplaza el accessCode en memoria sin reautenticar.
  /// Se usa cuando el backend rota la credencial tras una operación
  /// que no es un alta inicial (por ejemplo, unirse a un grupo).
  void updateSessionAccessCode(String newAccessCode) {
    final current = _credentials;

    if (current == null) {
      return;
    }

    final normalized = newAccessCode.trim().toUpperCase();

    if (normalized.isEmpty || normalized == current.accessCode) {
      return;
    }

    _credentials = StudentSessionCredentials(
      folio: current.folio,
      accessCode: normalized,
    );
    // Sin notifyListeners: el refresh posterior lo hará.
  }

  void signOut() {
    _credentials = null;
    _dashboard = null;
    _errorMessage = null;
    _status = StudentDashboardStatus.initial;
    notifyListeners();
  }
}
