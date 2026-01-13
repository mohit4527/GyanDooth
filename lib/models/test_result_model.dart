class TestResultFile {
  final String fileUrl;
  final String fileType;
  final String id;

  TestResultFile({
    required this.fileUrl,
    required this.fileType,
    required this.id,
  });

  factory TestResultFile.fromJson(Map<String, dynamic> json) {
    return TestResultFile(
      fileUrl: json['fileUrl'],
      fileType: json['fileType'],
      id: json['_id'],
    );
  }
}

class TestResult {
  final String testId;
  final String title;
  final String subject;
  final DateTime date;
  final int duration;
  final DateTime? submittedAt;
  final int? marks;
  final String? feedback;
  final List<TestResultFile> answerFiles;

  TestResult({
    required this.testId,
    required this.title,
    required this.subject,
    required this.date,
    required this.duration,
    this.submittedAt,
    this.marks,
    this.feedback,
    this.answerFiles = const [],
  });

  factory TestResult.fromJson(Map<String, dynamic> json) {
    return TestResult(
      testId: json['testId'],
      title: json['title'],
      subject: json['subject'],
      date: DateTime.parse(json['date']),
      duration: json['duration'],
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'])
          : null,
      marks: json['marks'],
      feedback: json['feedback'],
      answerFiles:
          (json['answerFiles'] as List?)
              ?.map((e) => TestResultFile.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class TestResultListResponse {
  final String studentId;
  final List<TestResult> results;

  TestResultListResponse({required this.studentId, required this.results});

  factory TestResultListResponse.fromJson(Map<String, dynamic> json) {
    return TestResultListResponse(
      studentId: json['studentId'],
      results: (json['results'] as List)
          .map((e) => TestResult.fromJson(e))
          .toList(),
    );
  }
}
