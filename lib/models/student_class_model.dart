class StudentClassAttachment {
  final String fileUrl;
  final String fileType;
  final String id;
  StudentClassAttachment({
    required this.fileUrl,
    required this.fileType,
    required this.id,
  });
  factory StudentClassAttachment.fromJson(Map<String, dynamic> json) =>
      StudentClassAttachment(
        fileUrl: json['fileUrl'],
        fileType: json['fileType'],
        id: json['_id'],
      );
}

class StudentClassTeacher {
  final String id;
  final String name;
  StudentClassTeacher({required this.id, required this.name});
  factory StudentClassTeacher.fromJson(Map<String, dynamic> json) =>
      StudentClassTeacher(id: json['_id'], name: json['name']);
}

class StudentSummary {
  final String id;
  final String name;
  StudentSummary({required this.id, required this.name});
  factory StudentSummary.fromJson(Map<String, dynamic> json) =>
      StudentSummary(id: json['_id'], name: json['name']);
}

class StudentClassModel {
  final String id;
  final String title;
  final String description;
  final String subject;
  final StudentClassTeacher teacher;
  final String liveLink;
  final DateTime startTime;
  final int duration;
  final List<StudentClassAttachment> attachments;
  final List<StudentSummary> students;
  StudentClassModel({
    required this.id,
    required this.title,
    required this.description,
    required this.subject,
    required this.teacher,
    required this.liveLink,
    required this.startTime,
    required this.duration,
    required this.attachments,
    required this.students,
  });
  factory StudentClassModel.fromJson(Map<String, dynamic> json) =>
      StudentClassModel(
        id: json['_id'],
        title: json['title'],
        description: json['description'],
        subject: json['subject'],
        teacher: StudentClassTeacher.fromJson(json['teacher']),
        liveLink: json['liveLink'],
        startTime: DateTime.parse(json['startTime']),
        duration: json['duration'],
        attachments: (json['attachments'] as List)
            .map((e) => StudentClassAttachment.fromJson(e))
            .toList(),
        students:
            (json['students'] as List?)
                ?.map((e) => StudentSummary.fromJson(e))
                .toList() ??
            [],
      );
}
