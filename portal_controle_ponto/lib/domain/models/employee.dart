class EmployeeRates {
  final double normalHourlyRate;
  final double overtime50Rate;
  final double overtime100Rate;

  const EmployeeRates({
    required this.normalHourlyRate,
    required this.overtime50Rate,
    required this.overtime100Rate,
  });

  factory EmployeeRates.fromJson(Map<String, dynamic> json) {
    return EmployeeRates(
      normalHourlyRate: (json['normalHourlyRate'] as num?)?.toDouble() ?? 0,
      overtime50Rate: (json['overtime50Rate'] as num?)?.toDouble() ?? 0,
      overtime100Rate: (json['overtime100Rate'] as num?)?.toDouble() ?? 0,
    );
  }

  static EmployeeRates compute(double monthlySalary, double weeklyHours) {
    final normal =
        weeklyHours > 0 && monthlySalary > 0 ? monthlySalary / (weeklyHours * 4.33) : 0.0;
    return EmployeeRates(
      normalHourlyRate: normal,
      overtime50Rate: normal * 1.5,
      overtime100Rate: normal * 2.0,
    );
  }
}

class Employee {
  final String id;
  final String fullName;
  final String username;
  final String role; // 'admin' | 'employee'
  final bool active;
  final double monthlySalary;
  final double weeklyHours;
  final String? workScheduleId;
  final String? workScheduleName;
  final bool hasFaceEnrolled;
  final String? faceThumbnailBase64;
  final String? faceUpdatedAt;
  final int monthWorkedMinutes;
  final int monthOvertimeMinutes;
  final double monthOvertimeValue;
  final EmployeeRates rates;

  const Employee({
    required this.id,
    required this.fullName,
    required this.username,
    required this.role,
    required this.active,
    required this.monthlySalary,
    required this.weeklyHours,
    this.workScheduleId,
    this.workScheduleName,
    required this.hasFaceEnrolled,
    this.faceThumbnailBase64,
    this.faceUpdatedAt,
    this.monthWorkedMinutes = 0,
    this.monthOvertimeMinutes = 0,
    this.monthOvertimeValue = 0,
    required this.rates,
  });

  bool get isAdmin => role == 'admin';

  factory Employee.fromJson(Map<String, dynamic> json) {
    final salary = (json['monthlySalary'] as num?)?.toDouble() ?? 0;
    final hours = (json['weeklyHours'] as num?)?.toDouble() ?? 44;
    return Employee(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      role: json['role'] as String? ?? 'employee',
      active: json['active'] as bool? ?? true,
      monthlySalary: salary,
      weeklyHours: hours,
      workScheduleId: json['workScheduleId'] as String?,
      workScheduleName: json['workScheduleName'] as String?,
      hasFaceEnrolled: json['hasFaceEnrolled'] as bool? ?? false,
      faceThumbnailBase64: json['faceThumbnailBase64'] as String?,
      faceUpdatedAt: json['faceUpdatedAt'] as String?,
      monthWorkedMinutes: (json['monthWorkedMinutes'] as num?)?.toInt() ?? 0,
      monthOvertimeMinutes: (json['monthOvertimeMinutes'] as num?)?.toInt() ?? 0,
      monthOvertimeValue: (json['monthOvertimeValue'] as num?)?.toDouble() ?? 0,
      rates: json['rates'] is Map<String, dynamic>
          ? EmployeeRates.fromJson(json['rates'] as Map<String, dynamic>)
          : EmployeeRates.compute(salary, hours),
    );
  }
}
