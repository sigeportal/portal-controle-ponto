import '../../domain/models/company_settings.dart';
import '../../domain/models/compensation_request.dart';
import '../../domain/models/dashboard_models.dart';
import '../../domain/models/employee.dart';
import '../../domain/models/report_models.dart';
import '../../domain/models/schedule_assignment.dart';
import '../../domain/models/time_record.dart';
import '../../domain/models/work_schedule.dart';
import '../services/api_client.dart';

class AdminRepository {
  AdminRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<AdminOverview> fetchOverview() async {
    final res = await _apiClient.getJson('/api/admin/overview');
    return AdminOverview.fromJson(res);
  }

  Future<List<TimeRecord>> fetchRecords({
    String? employeeId,
    String? startDate,
    String? endDate,
    String? status,
  }) async {
    final query = <String, String>{};
    if (employeeId != null && employeeId.isNotEmpty) {
      query['employeeId'] = employeeId;
    }
    if (startDate != null && startDate.isNotEmpty) query['startDate'] = startDate;
    if (endDate != null && endDate.isNotEmpty) query['endDate'] = endDate;
    if (status != null && status.isNotEmpty) query['status'] = status;

    final res = await _apiClient.getJson('/api/admin/records', query: query);
    final raw = res['records'] as List<dynamic>? ?? [];
    return raw
        .map((e) => TimeRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TimeRecord> createManualRecord(Map<String, dynamic> payload) async {
    final res = await _apiClient.postJson('/api/admin/records/manual', payload);
    return TimeRecord.fromJson(res['record'] as Map<String, dynamic>);
  }

  Future<TimeRecord> updateRecord(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.putJson('/api/admin/records/$id', payload);
    return TimeRecord.fromJson(res['record'] as Map<String, dynamic>);
  }

  Future<void> deleteRecord(String id) async {
    await _apiClient.deleteJson('/api/admin/records/$id');
  }

  Future<List<Employee>> fetchEmployees() async {
    final res = await _apiClient.getJson('/api/admin/employees');
    final raw = res['employees'] as List<dynamic>? ?? [];
    return raw
        .map((e) => Employee.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Employee> createEmployee(Map<String, dynamic> payload) async {
    final res = await _apiClient.postJson('/api/admin/employees', payload);
    return Employee.fromJson(res['employee'] as Map<String, dynamic>);
  }

  Future<Employee> updateEmployee(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.putJson('/api/admin/employees/$id', payload);
    return Employee.fromJson(res['employee'] as Map<String, dynamic>);
  }

  Future<void> assignEmployeeSchedule(
    String id,
    String? workScheduleId,
  ) async {
    await _apiClient.putJson('/api/admin/employees/$id/schedule', {
      'workScheduleId': workScheduleId,
    });
  }

  Future<Employee> enrollFace({
    required String employeeId,
    required String imageBase64,
    String? thumbnailBase64,
  }) async {
    final res = await _apiClient.postJson('/api/admin/employees/$employeeId/face', {
      'imageBase64': imageBase64,
      'thumbnailBase64': ?thumbnailBase64,
    });
    return Employee.fromJson(res['employee'] as Map<String, dynamic>);
  }

  Future<void> deleteEmployee(String id) async {
    await _apiClient.deleteJson('/api/admin/employees/$id');
  }

  Future<List<WorkSchedule>> fetchSchedules() async {
    final res = await _apiClient.getJson('/api/admin/schedules');
    final raw = res['schedules'] as List<dynamic>? ?? [];
    return raw
        .map((e) => WorkSchedule.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<WorkSchedule> createSchedule(Map<String, dynamic> payload) async {
    final res = await _apiClient.postJson('/api/admin/schedules', payload);
    return WorkSchedule.fromJson(res['schedule'] as Map<String, dynamic>);
  }

  Future<WorkSchedule> updateSchedule(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.putJson('/api/admin/schedules/$id', payload);
    return WorkSchedule.fromJson(res['schedule'] as Map<String, dynamic>);
  }

  Future<void> deleteSchedule(String id) async {
    await _apiClient.deleteJson('/api/admin/schedules/$id');
  }

  Future<List<ScheduleAssignment>> fetchAssignments() async {
    final res = await _apiClient.getJson('/api/admin/assignments');
    final raw = res['assignments'] as List<dynamic>? ?? [];
    return raw
        .map((e) => ScheduleAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ScheduleAssignment> createAssignment(
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.postJson('/api/admin/assignments', payload);
    return ScheduleAssignment.fromJson(
      res['assignment'] as Map<String, dynamic>,
    );
  }

  Future<int> copyWeekAssignments({
    required String sourceWeekMonday,
    required String targetWeekMonday,
  }) async {
    final res = await _apiClient.postJson('/api/admin/assignments/copy-week', {
      'sourceWeekMonday': sourceWeekMonday,
      'targetWeekMonday': targetWeekMonday,
    });
    return (res['copiedCount'] as num?)?.toInt() ?? 0;
  }

  Future<void> deleteAssignment(String id) async {
    await _apiClient.deleteJson('/api/admin/assignments/$id');
  }

  Future<List<CompensationRequest>> fetchCompensationRequests() async {
    final res = await _apiClient.getJson('/api/admin/compensation-requests');
    final raw = res['requests'] as List<dynamic>? ?? [];
    return raw
        .map((e) => CompensationRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> updateCompensationStatus(String id, String status) async {
    await _apiClient.putJson('/api/admin/compensation-requests/$id/status', {
      'status': status,
    });
  }

  Future<ReportResult> fetchReport({
    String? startDate,
    String? endDate,
    String? employeeId,
    String? status,
    String? dayType,
  }) async {
    final res = await _apiClient.getJson('/api/admin/reports', query: {
      if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
      if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
      if (employeeId != null && employeeId.isNotEmpty) 'employeeId': employeeId,
      if (status != null && status.isNotEmpty) 'status': status,
      if (dayType != null && dayType.isNotEmpty) 'dayType': dayType,
    });
    return ReportResult.fromJson(res);
  }

  Future<String> fetchReportCsv({
    String? startDate,
    String? endDate,
    String? employeeId,
    String? status,
    String? dayType,
  }) async {
    return _apiClient.getText('/api/admin/reports/csv', query: {
      if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
      if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
      if (employeeId != null && employeeId.isNotEmpty) 'employeeId': employeeId,
      if (status != null && status.isNotEmpty) 'status': status,
      if (dayType != null && dayType.isNotEmpty) 'dayType': dayType,
    });
  }

  Future<CompanySettings> fetchSettings() async {
    final res = await _apiClient.getJson('/api/admin/settings');
    return CompanySettings.fromJson(res['settings'] as Map<String, dynamic>);
  }

  Future<CompanySettings> saveSettings(CompanySettings settings) async {
    final res =
        await _apiClient.putJson('/api/admin/settings', settings.toJson());
    return CompanySettings.fromJson(res['settings'] as Map<String, dynamic>);
  }
}
