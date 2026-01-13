// lib/models/class_request_model.dart

class ClassRequest {
  final String? id;
  final String className;
  final String medium;
  final String subject;
  final String chapter;
  final String otherDetails;
  final String? status;
  final String? teacherResponse;
  final String? adminResponse;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ClassRequest({
    this.id,
    required this.className,
    required this.medium,
    required this.subject,
    required this.chapter,
    required this.otherDetails,
    this.status,
    this.teacherResponse,
    this.adminResponse,
    this.createdAt,
    this.updatedAt,
  });

  factory ClassRequest.fromJson(Map<String, dynamic> json) {
    return ClassRequest(
      id: json['_id'] ?? json['id'],
      className: json['className'] ?? '',
      medium: json['medium'] ?? '',
      subject: json['subject'] ?? '',
      chapter: json['chapter'] ?? '',
      otherDetails: json['otherDetails'] ?? '',
      status: json['status'],
      teacherResponse: json['teacherResponse'],
      adminResponse: json['adminResponse'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'className': className,
      'medium': medium,
      'subject': subject,
      'chapter': chapter,
      'otherDetails': otherDetails,
    };
  }

  String get statusDisplay {
    switch (status?.toLowerCase()) {
      case 'pending':
        return '⏳ Pending';
      case 'approved':
        return '✅ Approved';
      case 'rejected':
        return '❌ Rejected';
      case 'in_progress':
        return '🔄 In Progress';
      default:
        return '⏳ Pending';
    }
  }

  bool get hasResponse {
    return teacherResponse != null || adminResponse != null;
  }
}
