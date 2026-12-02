import 'package:flutter/foundation.dart';
import '../../../../data/repositories/employee_portal_repository.dart';
import '../../../../domain/models/dashboard_models.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required EmployeePortalRepository repository})
      : _repository = repository;

  final EmployeePortalRepository _repository;

  EmployeeDashboard? _dashboard;
  EmployeeDashboard? get dashboard => _dashboard;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _dashboard = await _repository.fetchDashboard();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<PunchResult> registerPunch({
    required String action,
    required String imageBase64,
  }) async {
    final result = await _repository.registerPunch(
      action: action,
      imageBase64: imageBase64,
    );
    await load();
    return result;
  }

  Future<void> submitCompensation({
    required String date,
    required double hours,
    required String reason,
  }) async {
    await _repository.createCompensationRequest(
      date: date,
      hours: hours,
      reason: reason,
    );
    await load();
  }
}
