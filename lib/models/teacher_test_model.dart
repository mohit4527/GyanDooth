class AssignedStudent {
  final String id;
  final String name;

  AssignedStudent({required this.id, required this.name});

  factory AssignedStudent.fromJson(Map<String, dynamic> json) {
    return AssignedStudent(id: json['_id'], name: json['name']);
  }
}

class TeacherTestFile {
  final String fileUrl;
  final String fileType;
  final String id;

  TeacherTestFile({
    required this.fileUrl,
    required this.fileType,
    required this.id,
  });

  factory TeacherTestFile.fromJson(Map<String, dynamic> json) {
    return TeacherTestFile(
      fileUrl: json['fileUrl'],
      fileType: json['fileType'],
      id: json['_id'],
    );
  }
}

class TeacherTestSubmission {
  final AssignedStudent student;
  final List<TeacherTestFile> files;
  final DateTime? submittedAt;
  final int? score;
  final String? remarks;
  final String id;

  TeacherTestSubmission({
    required this.student,
    required this.files,
    this.submittedAt,
    this.score,
    this.remarks,
    required this.id,
  });

  factory TeacherTestSubmission.fromJson(Map<String, dynamic> json) {
    return TeacherTestSubmission(
      student: AssignedStudent.fromJson(json['student']),
      files:
          (json['files'] as List?)
              ?.map((e) => TeacherTestFile.fromJson(e))
              .toList() ??
          [],
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'])
          : null,
      score: json['score'],
      remarks: json['remarks'],
      id: json['_id'],
    );
  }
}

class TeacherTest {
  final String id;
  final String title;
  final String description;
  final String subject;
  final DateTime date;
  final int duration;
  final List<AssignedStudent> assignedTo;
  final List<TeacherTestFile> questionFiles;
  final List<TeacherTestSubmission> submissions;

  TeacherTest({
    required this.id,
    required this.title,
    required this.description,
    required this.subject,
    required this.date,
    required this.duration,
    required this.assignedTo,
    required this.questionFiles,
    required this.submissions,
  });

  factory TeacherTest.fromJson(Map<String, dynamic> json) {
    return TeacherTest(
      id: json['_id'],
      title: json['title'],
      description: json['description'],
      subject: json['subject'],
      date: DateTime.parse(json['date']),
      duration: json['duration'],
      assignedTo:
          (json['assignedTo'] as List?)
              ?.map((e) => AssignedStudent.fromJson(e))
              .toList() ??
          [],
      questionFiles:
          (json['questionFiles'] as List?)
              ?.map((e) => TeacherTestFile.fromJson(e))
              .toList() ??
          [],
      submissions:
          (json['submissions'] as List?)
              ?.map((e) => TeacherTestSubmission.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class TeacherTestListResponse {
  final String teacherId;
  final List<TeacherTest> tests;

  TeacherTestListResponse({required this.teacherId, required this.tests});

  factory TeacherTestListResponse.fromJson(Map<String, dynamic> json) {
    return TeacherTestListResponse(
      teacherId: json['teacherId'],
      tests: (json['tests'] as List)
          .map((e) => TeacherTest.fromJson(e))
          .toList(),
    );
  }
}
