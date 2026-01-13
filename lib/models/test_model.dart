class TestUploadRequest {
  final String title;
  final String description;
  final String subject;
  final String date;
  final String duration;
  final List<String> assignedTo;
  final String questionFilePath; // Local file path

  TestUploadRequest({
    required this.title,
    required this.description,
    required this.subject,
    required this.date,
    required this.duration,
    required this.assignedTo,
    required this.questionFilePath,
  });
}

class TestUploadResponse {
  final String? message;
  final bool success;

  TestUploadResponse({this.message, this.success = false});

  factory TestUploadResponse.fromJson(Map<String, dynamic> json) {
    return TestUploadResponse(
      message: json['message'],
      success: json['message'] != null,
    );
  }
}
