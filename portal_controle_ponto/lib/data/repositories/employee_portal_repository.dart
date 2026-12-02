import '../../domain/models/compensation_request.dart';
import '../../domain/models/dashboard_models.dart';
import '../../domain/models/schedule_assignment.dart';
import '../../domain/models/time_record.dart';
import '../services/api_client.dart';

class PunchResult {
  final TimeRecord record;
  final int verificationScore;
  final List<String> availableActions;

  const PunchResult({
    required this.record,
    required this.verificationScore,
    required this.availableActions,
  });
}

class EmployeePortalRepository {
  EmployeePortalRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<EmployeeDashboard> fetchDashboard() async {
    final res = await _apiClient.getJson('/api/me/dashboard');
    return EmployeeDashboard.fromJson(res);
  }

  Future<PunchResult> registerPunch({
    required String action,
    required String imageBase64,
  }) async {
    final res = await _apiClient.postJson('/api/me/punch', {
      'action': action,
      'imageBase64': imageBase64,
    });
    final record = TimeRecord.fromJson(res['record'] as Map<String, dynamic>);
    final verification = res['verification'] as Map<String, dynamic>? ?? {};
    final actions = (res['availableActions'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    return PunchResult(
      record: record,
      verificationScore: (verification['score'] as num?)?.toInt() ?? 0,
      availableActions: actions,
    );
  }

  Future<List<MyScheduleDay>> fetchMySchedule(String month) async {
    final res = await _apiClient.getJson('/api/me/schedule', query: {
      'month': month,
    });
    final days = res['days'] as List<dynamic>? ?? [];
    return days
        .map((e) => MyScheduleDay.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CompensationRequest> createCompensationRequest({
    required String date,
    required double hours,
    required String reason,
  }) async {
    final res = await _apiClient.postJson('/api/me/compensation-requests', {
      'date': date,
      'hours': hours,
      'reason': reason,
    });
    return CompensationRequest.fromJson(
      res['request'] as Map<String, dynamic>,
    );
  }
}
