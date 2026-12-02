import 'package:flutter/foundation.dart';
import '../../../../data/repositories/admin_repository.dart';
import '../../../../domain/models/company_settings.dart';
import '../../../../domain/models/compensation_request.dart';
import '../../../../domain/models/dashboard_models.dart';
import '../../../../domain/models/employee.dart';
import '../../../../domain/models/report_models.dart';
import '../../../../domain/models/schedule_assignment.dart';
import '../../../../domain/models/time_record.dart';
import '../../../../domain/models/work_schedule.dart';

class AdminViewModel extends ChangeNotifier {
  AdminViewModel({required AdminRepository repository})
      : _repository = repository;

  final AdminRepository _repository;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  AdminOverview? _overview;
  AdminOverview? get overview => _overview;

  List<TimeRecord> _records = [];
  List<TimeRecord> get records => _records;

  List<Employee> _employees = [];
  List<Employee> get employees => _employees;

  List<WorkSchedule> _schedules = [];
  List<WorkSchedule> get schedules => _schedules;

  List<ScheduleAssignment> _assignments = [];
  List<ScheduleAssignment> get assignments => _assignments;

  List<CompensationRequest> _compensationRequests = [];
  List<CompensationRequest> get compensationRequests => _compensationRequests;

  CompanySettings? _settings;
  CompanySettings? get settings => _settings;

  ReportResult? _report;
  ReportResult? get report => _report;

  // Records filters
  String recordEmployeeFilter = 'all';
  String recordStartDate = '';
  String recordEndDate = '';

  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.fetchOverview(),
        _repository.fetchEmployees(),
        _repository.fetchSchedules(),
        _repository.fetchAssignments(),
        _repository.fetchCompensationRequests(),
        _repository.fetchSettings(),
      ]);

      _overview = results[0] as AdminOverview;
      _employees = results[1] as List<Employee>;
      _schedules = results[2] as List<WorkSchedule>;
      _assignments = results[3] as List<ScheduleAssignment>;
      _compensationRequests = results[4] as List<CompensationRequest>;
      _settings = results[5] as CompanySettings;

      await loadRecords();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadRecords() async {
    _records = await _repository.fetchRecords(
      employeeId: recordEmployeeFilter == 'all' ? null : recordEmployeeFilter,
      startDate: recordStartDate.isEmpty ? null : recordStartDate,
      endDate: recordEndDate.isEmpty ? null : recordEndDate,
    );
    notifyListeners();
  }

  Future<void> refreshOverviewAndEmployees() async {
    final res = await Future.wait([
      _repository.fetchOverview(),
      _repository.fetchEmployees(),
    ]);
    _overview = res[0] as AdminOverview;
    _employees = res[1] as List<Employee>;
    notifyListeners();
  }

  Future<void> createManualRecord(Map<String, dynamic> payload) async {
    await _repository.createManualRecord(payload);
    await Future.wait([loadRecords(), refreshOverviewAndEmployees()]);
  }

  Future<void> updateRecord(String id, Map<String, dynamic> payload) async {
    await _repository.updateRecord(id, payload);
    await Future.wait([loadRecords(), refreshOverviewAndEmployees()]);
  }

  Future<void> deleteRecord(String id) async {
    await _repository.deleteRecord(id);
    await Future.wait([loadRecords(), refreshOverviewAndEmployees()]);
  }

  Future<void> createEmployee(Map<String, dynamic> payload) async {
    await _repository.createEmployee(payload);
    await refreshOverviewAndEmployees();
  }

  Future<void> updateEmployee(String id, Map<String, dynamic> payload) async {
    await _repository.updateEmployee(id, payload);
    await refreshOverviewAndEmployees();
  }

  Future<void> assignSchedule(String id, String? scheduleId) async {
    await _repository.assignEmployeeSchedule(id, scheduleId);
    await Future.wait([
      refreshOverviewAndEmployees(),
      loadSchedules(),
    ]);
  }

  Future<void> enrollFace({
    required String employeeId,
    required String imageBase64,
    String? thumbnailBase64,
  }) async {
    await _repository.enrollFace(
      employeeId: employeeId,
      imageBase64: imageBase64,
      thumbnailBase64: thumbnailBase64,
    );
    await refreshOverviewAndEmployees();
  }

  Future<void> deleteEmployee(String id) async {
    await _repository.deleteEmployee(id);
    await refreshOverviewAndEmployees();
  }

  Future<void> loadSchedules() async {
    _schedules = await _repository.fetchSchedules();
    notifyListeners();
  }

  Future<void> saveSchedule(String? id, Map<String, dynamic> payload) async {
    if (id == null) {
      await _repository.createSchedule(payload);
    } else {
      await _repository.updateSchedule(id, payload);
    }
    await Future.wait([loadSchedules(), refreshOverviewAndEmployees()]);
  }

  Future<void> deleteSchedule(String id) async {
    await _repository.deleteSchedule(id);
    await Future.wait([loadSchedules(), refreshOverviewAndEmployees()]);
  }

  Future<void> loadAssignments() async {
    _assignments = await _repository.fetchAssignments();
    notifyListeners();
  }

  Future<void> createAssignment(Map<String, dynamic> payload) async {
    await _repository.createAssignment(payload);
    await loadAssignments();
  }

  Future<int> copyWeekAssignments({
    required String sourceMonday,
    required String targetMonday,
  }) async {
    final count = await _repository.copyWeekAssignments(
      sourceWeekMonday: sourceMonday,
      targetWeekMonday: targetMonday,
    );
    await loadAssignments();
    return count;
  }

  Future<void> deleteAssignment(String id) async {
    await _repository.deleteAssignment(id);
    await loadAssignments();
  }

  Future<void> reviewCompensation(String id, String status) async {
    await _repository.updateCompensationStatus(id, status);
    _compensationRequests = await _repository.fetchCompensationRequests();
    _overview = await _repository.fetchOverview();
    notifyListeners();
  }

  Future<ReportResult> loadReport({
    String? startDate,
    String? endDate,
    String? employeeId,
    String? status,
    String? dayType,
  }) async {
    _report = await _repository.fetchReport(
      startDate: startDate,
      endDate: endDate,
      employeeId: employeeId,
      status: status,
      dayType: dayType,
    );
    notifyListeners();
    return _report!;
  }

  Future<String> fetchReportCsv({
    String? startDate,
    String? endDate,
    String? employeeId,
    String? status,
    String? dayType,
  }) {
    return _repository.fetchReportCsv(
      startDate: startDate,
      endDate: endDate,
      employeeId: employeeId,
      status: status,
      dayType: dayType,
    );
  }

  Future<void> saveSettings(CompanySettings newSettings) async {
    _settings = await _repository.saveSettings(newSettings);
    notifyListeners();
  }
}
