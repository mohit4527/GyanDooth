class LiveClassRequest {
  final String liveStreamId;
  final String mode;
  final List<String> assignedStudents;
  final int seats;
  final String classLevel;
  final String medium;
  final String topic;
  final DateTime startTime;
  final DateTime endTime;

  LiveClassRequest({
    required this.liveStreamId,
    required this.mode,
    required this.assignedStudents,
    required this.seats,
    required this.classLevel,
    required this.medium,
    required this.topic,
    required this.startTime,
    required this.endTime,
  });

  Map<String, dynamic> toJson() {
    return {
      'liveStreamId': liveStreamId,
      'mode': mode,
      'assignedStudents': assignedStudents,
      'seats': seats,
      'class': classLevel,
      'medium': medium,
      'topic': topic,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
    };
  }
}

class LiveClassResponse {
  final String message;
  final String? liveClassId;
  final bool success;

  LiveClassResponse({
    required this.message,
    this.liveClassId,
    required this.success,
  });

  factory LiveClassResponse.fromJson(Map<String, dynamic> json) {
    return LiveClassResponse(
      message: json['message'] ?? '',
      liveClassId: json['liveClassId'],
      success: json['success'] ?? false,
    );
  }
}
