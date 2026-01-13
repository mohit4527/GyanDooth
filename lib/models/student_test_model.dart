class StudentTest {
  final String id;
  final String title;
  final String description;
  final String subject;
  final DateTime date;
  final int duration;
  final List<TestFile> questionFiles;

  StudentTest({
    required this.id,
    required this.title,
    required this.description,
    required this.subject,
    required this.date,
    required this.duration,
    required this.questionFiles,
  });

  factory StudentTest.fromJson(Map<String, dynamic> json) {
    return StudentTest(
      id: json['_id'],
      title: json['title'],
      description: json['description'],
      subject: json['subject'],
      date: DateTime.parse(json['date']),
      duration: json['duration'],
      questionFiles:
          (json['questionFiles'] as List?)
              ?.map((e) => TestFile.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class TestFile {
  final String fileUrl;
  final String fileType;
  final String id;

  TestFile({required this.fileUrl, required this.fileType, required this.id});

  factory TestFile.fromJson(Map<String, dynamic> json) {
    return TestFile(
      fileUrl: json['fileUrl'],
      fileType: json['fileType'],
      id: json['_id'],
    );
  }
}

class StudentTestListResponse {
  final String studentId;
  final List<StudentTest> tests;

  StudentTestListResponse({required this.studentId, required this.tests});

  factory StudentTestListResponse.fromJson(Map<String, dynamic> json) {
    return StudentTestListResponse(
      studentId: json['studentId'],
      tests: (json['tests'] as List)
          .map((e) => StudentTest.fromJson(e))
          .toList(),
    );
  }
}
