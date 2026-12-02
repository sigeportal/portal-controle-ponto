import 'work_schedule.dart';

class CompanyDayHours {
  final bool enabled;
  final String? openTime;
  final String? closeTime;

  const CompanyDayHours({
    required this.enabled,
    this.openTime,
    this.closeTime,
  });

  factory CompanyDayHours.fromJson(Map<String, dynamic> json) {
    return CompanyDayHours(
      enabled: json['enabled'] as bool? ?? false,
      openTime: json['openTime'] as String?,
      closeTime: json['closeTime'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'openTime': openTime,
        'closeTime': closeTime,
      };

  CompanyDayHours copyWith({
    bool? enabled,
    String? openTime,
    String? closeTime,
  }) {
    return CompanyDayHours(
      enabled: enabled ?? this.enabled,
      openTime: openTime ?? this.openTime,
      closeTime: closeTime ?? this.closeTime,
    );
  }
}

class Holiday {
  final String id;
  final String name;
  final String date; // YYYY-MM-DD
  final bool recurring;
  final String scope; // national, municipal, state

  const Holiday({
    required this.id,
    required this.name,
    required this.date,
    required this.recurring,
    required this.scope,
  });

  factory Holiday.fromJson(Map<String, dynamic> json) {
    return Holiday(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      date: json['date'] as String? ?? '',
      recurring: json['recurring'] as bool? ?? false,
      scope: json['scope'] as String? ?? 'national',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'date': date,
        'recurring': recurring,
        'scope': scope,
      };
}

class CompanySettings {
  final String id;
  final String companyName;
  final int facialThreshold;
  final Map<String, CompanyDayHours> weeklyHours;
  final List<Holiday> holidays;

  const CompanySettings({
    required this.id,
    required this.companyName,
    required this.facialThreshold,
    required this.weeklyHours,
    required this.holidays,
  });

  factory CompanySettings.fromJson(Map<String, dynamic> json) {
    final rawHours = json['weeklyHours'] as Map<String, dynamic>? ?? {};
    final parsed = <String, CompanyDayHours>{};
    for (final k in orderedDayKeys) {
      final item = rawHours[k] as Map<String, dynamic>?;
      parsed[k] = item != null
          ? CompanyDayHours.fromJson(item)
          : const CompanyDayHours(
              enabled: false,
              openTime: '08:00',
              closeTime: '18:00',
            );
    }
    final rawHolidays = json['holidays'] as List<dynamic>? ?? [];
    return CompanySettings(
      id: json['id'] as String? ?? 'company',
      companyName: json['companyName'] as String? ?? 'Inttense',
      facialThreshold: (json['facialThreshold'] as num?)?.toInt() ?? 65,
      weeklyHours: parsed,
      holidays: rawHolidays
          .map((e) => Holiday.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'facialThreshold': facialThreshold,
        'weeklyHours': weeklyHours.map((k, v) => MapEntry(k, v.toJson())),
        'holidays': holidays.map((h) => h.toJson()).toList(),
      };
}
