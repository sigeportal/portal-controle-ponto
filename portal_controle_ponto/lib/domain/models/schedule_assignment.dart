class ScheduleAssignment {
  final String id;
  final String employeeId;
  final String employeeName;
  final String workScheduleId;
  final String workScheduleName;
  final String recurrence; // once, weekly, biweekly, monthly
  final String startDate; // YYYY-MM-DD
  final String? endDate;
  final String? notes;

  const ScheduleAssignment({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.workScheduleId,
    required this.workScheduleName,
    required this.recurrence,
    required this.startDate,
    this.endDate,
    this.notes,
  });

  factory ScheduleAssignment.fromJson(Map<String, dynamic> json) {
    return ScheduleAssignment(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String? ?? '',
      employeeName: json['employeeName'] as String? ?? '',
      workScheduleId: json['workScheduleId'] as String? ?? '',
      workScheduleName: json['workScheduleName'] as String? ?? '',
      recurrence: json['recurrence'] as String? ?? 'once',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String?,
      notes: json['notes'] as String?,
    );
  }

  bool coversDate(String dateStr) {
    if (dateStr.compareTo(startDate) < 0) return false;
    if (endDate != null && dateStr.compareTo(endDate!) > 0) return false;
    if (recurrence == 'once') return dateStr == startDate;

    final start = DateTime.parse(startDate);
    final target = DateTime.parse(dateStr);
    final diffDays = target.difference(start).inDays;
    if (diffDays < 0) return false;

    switch (recurrence) {
      case 'weekly':
        return diffDays % 7 == 0;
      case 'biweekly':
        return diffDays % 14 == 0;
      case 'monthly':
        return start.day == target.day;
      default:
        return false;
    }
  }
}

class MyScheduleDay {
  final String date;
  final String dayKey;
  final bool isHoliday;
  final String? holidayName;
  final String? scheduleName;
  final bool enabled;
  final String? startTime;
  final String? endTime;
  final int lunchMinutes;

  const MyScheduleDay({
    required this.date,
    required this.dayKey,
    required this.isHoliday,
    this.holidayName,
    this.scheduleName,
    required this.enabled,
    this.startTime,
    this.endTime,
    required this.lunchMinutes,
  });

  factory MyScheduleDay.fromJson(Map<String, dynamic> json) {
    return MyScheduleDay(
      date: json['date'] as String? ?? '',
      dayKey: json['dayKey'] as String? ?? 'monday',
      isHoliday: json['isHoliday'] as bool? ?? false,
      holidayName: json['holidayName'] as String?,
      scheduleName: json['scheduleName'] as String?,
      enabled: json['enabled'] as bool? ?? false,
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
      lunchMinutes: (json['lunchMinutes'] as num?)?.toInt() ?? 0,
    );
  }
}
