import 'compensation_request.dart';
import 'employee.dart';
import 'time_record.dart';

class EmployeeDashboard {
  final Employee user;
  final String companyName;
  final String today;
  final TimeRecord? todayRecord;
  final List<String> availableActions;
  final int bankHoursMinutes;
  final int todayWorkedMinutes;
  final int weekWorkedMinutes;
  final int monthWorkedMinutes;
  final int monthOvertimeMinutes;
  final double monthOvertimeValue;
  final List<CompensationRequest> compensationRequests;
  final List<TimeRecord> recentRecords;

  const EmployeeDashboard({
    required this.user,
    required this.companyName,
    required this.today,
    this.todayRecord,
    required this.availableActions,
    required this.bankHoursMinutes,
    required this.todayWorkedMinutes,
    required this.weekWorkedMinutes,
    required this.monthWorkedMinutes,
    required this.monthOvertimeMinutes,
    required this.monthOvertimeValue,
    required this.compensationRequests,
    required this.recentRecords,
  });

  factory EmployeeDashboard.fromJson(Map<String, dynamic> json) {
    final kpis = json['kpis'] as Map<String, dynamic>? ?? {};
    final rawActions = json['availableActions'] as List<dynamic>? ?? [];
    final rawReqs = json['compensationRequests'] as List<dynamic>? ?? [];
    final rawRecs = json['recentRecords'] as List<dynamic>? ?? [];

    return EmployeeDashboard(
      user: Employee.fromJson(json['user'] as Map<String, dynamic>),
      companyName: json['companyName'] as String? ?? 'Inttense',
      today: json['today'] as String? ?? '',
      todayRecord: json['todayRecord'] is Map<String, dynamic>
          ? TimeRecord.fromJson(json['todayRecord'] as Map<String, dynamic>)
          : null,
      availableActions: rawActions.map((e) => e.toString()).toList(),
      bankHoursMinutes: (json['bankHoursMinutes'] as num?)?.toInt() ?? 0,
      todayWorkedMinutes: (kpis['todayWorkedMinutes'] as num?)?.toInt() ?? 0,
      weekWorkedMinutes: (kpis['weekWorkedMinutes'] as num?)?.toInt() ?? 0,
      monthWorkedMinutes: (kpis['monthWorkedMinutes'] as num?)?.toInt() ?? 0,
      monthOvertimeMinutes: (kpis['monthOvertimeMinutes'] as num?)?.toInt() ?? 0,
      monthOvertimeValue:
          (kpis['monthOvertimeValue'] as num?)?.toDouble() ?? 0,
      compensationRequests: rawReqs
          .map((e) => CompensationRequest.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentRecords: rawRecs
          .map((e) => TimeRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AdminOverview {
  final int totalEmployees;
  final int monthRecordsCount;
  final int monthOvertimeMinutes;
  final double monthOvertimeValue;
  final int openTodayCount;
  final int pendingRequestsCount;

  const AdminOverview({
    required this.totalEmployees,
    required this.monthRecordsCount,
    required this.monthOvertimeMinutes,
    required this.monthOvertimeValue,
    required this.openTodayCount,
    required this.pendingRequestsCount,
  });

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    return AdminOverview(
      totalEmployees: (json['totalEmployees'] as num?)?.toInt() ?? 0,
      monthRecordsCount: (json['monthRecordsCount'] as num?)?.toInt() ?? 0,
      monthOvertimeMinutes:
          (json['monthOvertimeMinutes'] as num?)?.toInt() ?? 0,
      monthOvertimeValue:
          (json['monthOvertimeValue'] as num?)?.toDouble() ?? 0,
      openTodayCount: (json['openTodayCount'] as num?)?.toInt() ?? 0,
      pendingRequestsCount:
          (json['pendingRequestsCount'] as num?)?.toInt() ?? 0,
    );
  }
}
