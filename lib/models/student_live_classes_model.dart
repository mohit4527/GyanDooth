class StudentLiveClassesResponse {
  final bool success;
  final List<StudentLiveClass> liveClasses;

  StudentLiveClassesResponse({
    required this.success,
    required this.liveClasses,
  });

  factory StudentLiveClassesResponse.fromJson(Map<String, dynamic> json) {
    try {
      List<StudentLiveClass> classes = [];

      // Try multiple possible response formats
      if (json['liveClasses'] != null && json['liveClasses'] is List) {
        classes = (json['liveClasses'] as List<dynamic>)
            .map((liveClass) {
              try {
                return StudentLiveClass.fromJson(liveClass);
              } catch (e) {
                print('Error parsing student live class: $e');
                return null;
              }
            })
            .where((element) => element != null)
            .cast<StudentLiveClass>()
            .toList();
      } else if (json['data'] != null && json['data'] is List) {
        classes = (json['data'] as List<dynamic>)
            .map((liveClass) {
              try {
                return StudentLiveClass.fromJson(liveClass);
              } catch (e) {
                print('Error parsing student live class: $e');
                return null;
              }
            })
            .where((element) => element != null)
            .cast<StudentLiveClass>()
            .toList();
      }

      return StudentLiveClassesResponse(
        success: json['success'] ?? true,
        liveClasses: classes,
      );
    } catch (e) {
      print('Error parsing StudentLiveClassesResponse: $e');
      return StudentLiveClassesResponse(success: false, liveClasses: []);
    }
  }
}

class StudentLiveClass {
  final String id;
  final UserInfo userId;
  final String username;
  final String liveStreamId;
  final String mode;
  final List<AssignedStudent> assignedStudents;
  final List<JoinedStudent> joinedStudents;
  final int? seats;
  final String classLevel;
  final String medium;
  final String topic;
  final DateTime startTime;
  final DateTime endTime;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int joinedCount;

  StudentLiveClass({
    required this.id,
    required this.userId,
    required this.username,
    required this.liveStreamId,
    required this.mode,
    required this.assignedStudents,
    required this.joinedStudents,
    this.seats,
    required this.classLevel,
    required this.medium,
    required this.topic,
    required this.startTime,
    required this.endTime,
    required this.createdAt,
    required this.updatedAt,
    required this.joinedCount,
  });

  factory StudentLiveClass.fromJson(Map<String, dynamic> json) {
    return StudentLiveClass(
      id: json['_id'] ?? '',
      userId: UserInfo.fromJson(json['userId']),
      username: json['username'] ?? '',
      liveStreamId: json['liveStreamId'] ?? '',
      mode: json['mode'] ?? '',
      assignedStudents:
          (json['assignedStudents'] as List<dynamic>?)
              ?.map((student) => AssignedStudent.fromJson(student))
              .toList() ??
          [],
      joinedStudents:
          (json['joinedStudents'] as List<dynamic>?)
              ?.map((student) => JoinedStudent.fromJson(student))
              .toList() ??
          [],
      seats: json['seats'],
      classLevel: json['class'] ?? '',
      medium: json['medium'] ?? '',
      topic: json['topic'] ?? '',
      startTime: DateTime.parse(
        json['startTime'] ?? DateTime.now().toIso8601String(),
      ),
      endTime: DateTime.parse(
        json['endTime'] ?? DateTime.now().toIso8601String(),
      ),
      createdAt: DateTime.parse(
        json['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updatedAt'] ?? DateTime.now().toIso8601String(),
      ),
      joinedCount: json['joinedCount'] ?? 0,
    );
  }
}

class UserInfo {
  final String id;
  final String name;

  UserInfo({required this.id, required this.name});

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    return UserInfo(id: json['_id'] ?? '', name: json['name'] ?? '');
  }
}

class AssignedStudent {
  final String id;
  final String studentId;
  final String name;

  AssignedStudent({
    required this.id,
    required this.studentId,
    required this.name,
  });

  factory AssignedStudent.fromJson(Map<String, dynamic> json) {
    return AssignedStudent(
      id: json['_id'] ?? '',
      studentId: json['studentId'] ?? '',
      name: json['name'] ?? '',
    );
  }
}

class JoinedStudent {
  final String id;
  final String studentId;
  final String name;

  JoinedStudent({
    required this.id,
    required this.studentId,
    required this.name,
  });

  factory JoinedStudent.fromJson(Map<String, dynamic> json) {
    return JoinedStudent(
      id: json['_id'] ?? '',
      studentId: json['studentId'] ?? '',
      name: json['name'] ?? '',
    );
  }
}
