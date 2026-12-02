class EmployeeReportRow {
  final String employeeId;
  final String employeeName;
  final String username;
  final int recordsCount;
  final int totalWorkedMinutes;
  final int totalOvertimeMinutes;
  final double totalOvertimeValue;
  final int weekdayMinutes;
  final int saturdayMinutes;
  final int sundayMinutes;
  final int holidayMinutes;
  final int overtimeWeekdayMinutes;
  final int overtimeSaturdayMinutes;
  final int overtimeSundayMinutes;
  final int overtimeHolidayMinutes;

  const EmployeeReportRow({
    required this.employeeId,
    required this.employeeName,
    required this.username,
    required this.recordsCount,
    required this.totalWorkedMinutes,
    required this.totalOvertimeMinutes,
    required this.totalOvertimeValue,
    required this.weekdayMinutes,
    required this.saturdayMinutes,
    required this.sundayMinutes,
    required this.holidayMinutes,
    required this.overtimeWeekdayMinutes,
    required this.overtimeSaturdayMinutes,
    required this.overtimeSundayMinutes,
    required this.overtimeHolidayMinutes,
  });

  factory EmployeeReportRow.fromJson(Map<String, dynamic> json) {
    return EmployeeReportRow(
      employeeId: json['employeeId'] as String? ?? '',
      employeeName: json['employeeName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      recordsCount: (json['recordsCount'] as num?)?.toInt() ?? 0,
      totalWorkedMinutes: (json['totalWorkedMinutes'] as num?)?.toInt() ?? 0,
      totalOvertimeMinutes: (json['totalOvertimeMinutes'] as num?)?.toInt() ?? 0,
      totalOvertimeValue: (json['totalOvertimeValue'] as num?)?.toDouble() ?? 0,
      weekdayMinutes: (json['weekdayMinutes'] as num?)?.toInt() ?? 0,
      saturdayMinutes: (json['saturdayMinutes'] as num?)?.toInt() ?? 0,
      sundayMinutes: (json['sundayMinutes'] as num?)?.toInt() ?? 0,
      holidayMinutes: (json['holidayMinutes'] as num?)?.toInt() ?? 0,
      overtimeWeekdayMinutes:
          (json['overtimeWeekdayMinutes'] as num?)?.toInt() ?? 0,
      overtimeSaturdayMinutes:
          (json['overtimeSaturdayMinutes'] as num?)?.toInt() ?? 0,
      overtimeSundayMinutes:
          (json['overtimeSundayMinutes'] as num?)?.toInt() ?? 0,
      overtimeHolidayMinutes:
          (json['overtimeHolidayMinutes'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReportResult {
  final String startDate;
  final String endDate;
  final int totalRecords;
  final int totalEmployees;
  final List<EmployeeReportRow> rows;

  const ReportResult({
    required this.startDate,
    required this.endDate,
    required this.totalRecords,
    required this.totalEmployees,
    required this.rows,
  });

  factory ReportResult.fromJson(Map<String, dynamic> json) {
    final rawRows = json['rows'] as List<dynamic>? ?? [];
    return ReportResult(
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      totalRecords: (json['totalRecords'] as num?)?.toInt() ?? 0,
      totalEmployees: (json['totalEmployees'] as num?)?.toInt() ?? 0,
      rows: rawRows
          .map((e) => EmployeeReportRow.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
