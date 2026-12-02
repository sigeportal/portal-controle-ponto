const List<String> orderedDayKeys = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

const Map<String, String> dayLabelsPt = {
  'monday': 'Segunda-feira',
  'tuesday': 'Terça-feira',
  'wednesday': 'Quarta-feira',
  'thursday': 'Quinta-feira',
  'friday': 'Sexta-feira',
  'saturday': 'Sábado',
  'sunday': 'Domingo',
};

class DaySchedule {
  final bool enabled;
  final String? startTime;
  final String? endTime;
  final int lunchMinutes;

  const DaySchedule({
    required this.enabled,
    this.startTime,
    this.endTime,
    required this.lunchMinutes,
  });

  factory DaySchedule.fromJson(Map<String, dynamic> json) {
    return DaySchedule(
      enabled: json['enabled'] as bool? ?? false,
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
      lunchMinutes: (json['lunchMinutes'] as num?)?.toInt() ?? 60,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'startTime': startTime,
        'endTime': endTime,
        'lunchMinutes': lunchMinutes,
      };

  DaySchedule copyWith({
    bool? enabled,
    String? startTime,
    String? endTime,
    int? lunchMinutes,
  }) {
    return DaySchedule(
      enabled: enabled ?? this.enabled,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      lunchMinutes: lunchMinutes ?? this.lunchMinutes,
    );
  }
}

class WorkSchedule {
  final String id;
  final String name;
  final Map<String, DaySchedule> days;
  final int assignedEmployeesCount;

  const WorkSchedule({
    required this.id,
    required this.name,
    required this.days,
    this.assignedEmployeesCount = 0,
  });

  factory WorkSchedule.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as Map<String, dynamic>? ?? {};
    final parsed = <String, DaySchedule>{};
    for (final k in orderedDayKeys) {
      final item = rawDays[k] as Map<String, dynamic>?;
      parsed[k] = item != null
          ? DaySchedule.fromJson(item)
          : const DaySchedule(
              enabled: false,
              startTime: '08:00',
              endTime: '18:00',
              lunchMinutes: 60,
            );
    }
    return WorkSchedule(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      days: parsed,
      assignedEmployeesCount:
          (json['assignedEmployeesCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'days': days.map((k, v) => MapEntry(k, v.toJson())),
      };
}
