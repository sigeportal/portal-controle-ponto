class TimeRecord {
  final String id;
  final String employeeId;
  final String employeeName;
  final String date; // YYYY-MM-DD
  final String? clockIn;
  final String? lunchStart;
  final String? lunchEnd;
  final String? snackStart;
  final String? snackEnd;
  final String? clockOut;
  final int workedMinutes;
  final int overtimeMinutes;
  final double overtimeValue;
  final String dayType;
  final String status; // 'open' | 'concluded'
  final bool isManual;
  final bool facialVerified;
  final int? facialScore;
  final String? notes;

  const TimeRecord({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.date,
    this.clockIn,
    this.lunchStart,
    this.lunchEnd,
    this.snackStart,
    this.snackEnd,
    this.clockOut,
    required this.workedMinutes,
    required this.overtimeMinutes,
    required this.overtimeValue,
    required this.dayType,
    required this.status,
    required this.isManual,
    required this.facialVerified,
    this.facialScore,
    this.notes,
  });

  bool get isConcluded => status == 'concluded';

  factory TimeRecord.fromJson(Map<String, dynamic> json) {
    return TimeRecord(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String? ?? '',
      employeeName: json['employeeName'] as String? ?? '',
      date: json['date'] as String? ?? '',
      clockIn: json['clockIn'] as String?,
      lunchStart: json['lunchStart'] as String?,
      lunchEnd: json['lunchEnd'] as String?,
      snackStart: json['snackStart'] as String?,
      snackEnd: json['snackEnd'] as String?,
      clockOut: json['clockOut'] as String?,
      workedMinutes: (json['workedMinutes'] as num?)?.toInt() ?? 0,
      overtimeMinutes: (json['overtimeMinutes'] as num?)?.toInt() ?? 0,
      overtimeValue: (json['overtimeValue'] as num?)?.toDouble() ?? 0,
      dayType: json['dayType'] as String? ?? 'weekday',
      status: json['status'] as String? ?? 'open',
      isManual: json['isManual'] as bool? ?? false,
      facialVerified: json['facialVerified'] as bool? ?? false,
      facialScore: (json['facialScore'] as num?)?.toInt(),
      notes: json['notes'] as String?,
    );
  }
}
