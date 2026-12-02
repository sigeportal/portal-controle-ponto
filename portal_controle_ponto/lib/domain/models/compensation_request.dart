class CompensationRequest {
  final String id;
  final String employeeId;
  final String employeeName;
  final String date; // YYYY-MM-DD
  final double hours;
  final String reason;
  final String status; // pending, approved, rejected
  final String? reviewedBy;
  final String? reviewedAt;
  final String createdAt;

  const CompensationRequest({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.hours,
    required this.reason,
    required this.status,
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
  });

  factory CompensationRequest.fromJson(Map<String, dynamic> json) {
    return CompensationRequest(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String? ?? '',
      employeeName: json['employeeName'] as String? ?? '',
      date: json['date'] as String? ?? '',
      hours: (json['hours'] as num?)?.toDouble() ?? 0,
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      reviewedBy: json['reviewedBy'] as String?,
      reviewedAt: json['reviewedAt'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }
}
