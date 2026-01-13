class LivestreamResponse {
  final bool success;
  final int count;
  final List<LivestreamModel> streams;

  LivestreamResponse({
    required this.success,
    required this.count,
    required this.streams,
  });

  factory LivestreamResponse.fromJson(Map<String, dynamic> json) {
    return LivestreamResponse(
      success: json['success'] ?? false,
      count: json['count'] ?? 0,
      streams:
          (json['streams'] as List<dynamic>?)
              ?.map((item) => LivestreamModel.fromJson(item))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'count': count,
      'streams': streams.map((stream) => stream.toJson()).toList(),
    };
  }
}

class LivestreamModel {
  final String id;
  final String description;
  final String title;
  final ClassInfo? classId;
  final String medium;
  final String subject;
  final TeacherInfo teacher;
  final DateTime scheduledDate;
  final DateTime scheduledStartTime;
  final List<String> accessibleStudents;
  final DateTime? actualEndTime;
  final DateTime? actualStartTime;
  final DateTime? endedAt;
  final bool isLive;
  final String privacy;
  final DateTime scheduledEndTime;
  final DateTime? startedAt;
  final String status;
  final String youtubeBroadcastId;
  final String youtubeEmbedUrl;
  final String youtubeStreamKey;
  final String youtubeStreamUrl;
  final String youtubeVideoId;

  LivestreamModel({
    required this.id,
    required this.description,
    required this.title,
    this.classId,
    required this.medium,
    required this.subject,
    required this.teacher,
    required this.scheduledDate,
    required this.scheduledStartTime,
    required this.accessibleStudents,
    this.actualEndTime,
    this.actualStartTime,
    this.endedAt,
    required this.isLive,
    required this.privacy,
    required this.scheduledEndTime,
    this.startedAt,
    required this.status,
    required this.youtubeBroadcastId,
    required this.youtubeEmbedUrl,
    required this.youtubeStreamKey,
    required this.youtubeStreamUrl,
    required this.youtubeVideoId,
  });

  factory LivestreamModel.fromJson(Map<String, dynamic> json) {
    return LivestreamModel(
      id: json['_id'] ?? '',
      description: json['description'] ?? '',
      title: json['title'] ?? '',
      classId: json['classId'] != null
          ? ClassInfo.fromJson(json['classId'])
          : null,
      medium: json['medium'] ?? '',
      subject: json['subject'] ?? '',
      teacher: TeacherInfo.fromJson(json['teacher']),
      scheduledDate: DateTime.parse(json['scheduledDate']),
      scheduledStartTime: DateTime.parse(json['scheduledStartTime']),
      accessibleStudents: List<String>.from(json['accessibleStudents'] ?? []),
      actualEndTime: json['actualEndTime'] != null
          ? DateTime.parse(json['actualEndTime'])
          : null,
      actualStartTime: json['actualStartTime'] != null
          ? DateTime.parse(json['actualStartTime'])
          : null,
      endedAt: json['endedAt'] != null ? DateTime.parse(json['endedAt']) : null,
      isLive: json['isLive'] ?? false,
      privacy: json['privacy'] ?? '',
      scheduledEndTime: DateTime.parse(json['scheduledEndTime']),
      startedAt: json['startedAt'] != null
          ? DateTime.parse(json['startedAt'])
          : null,
      status: json['status'] ?? '',
      youtubeBroadcastId: json['youtubeBroadcastId'] ?? '',
      youtubeEmbedUrl: json['youtubeEmbedUrl'] ?? '',
      youtubeStreamKey: json['youtubeStreamKey'] ?? '',
      youtubeStreamUrl: json['youtubeStreamUrl'] ?? '',
      youtubeVideoId: json['youtubeVideoId'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'description': description,
      'title': title,
      'classId': classId?.toJson(),
      'medium': medium,
      'subject': subject,
      'teacher': teacher.toJson(),
      'scheduledDate': scheduledDate.toIso8601String(),
      'scheduledStartTime': scheduledStartTime.toIso8601String(),
      'accessibleStudents': accessibleStudents,
      'actualEndTime': actualEndTime?.toIso8601String(),
      'actualStartTime': actualStartTime?.toIso8601String(),
      'endedAt': endedAt?.toIso8601String(),
      'isLive': isLive,
      'privacy': privacy,
      'scheduledEndTime': scheduledEndTime.toIso8601String(),
      'startedAt': startedAt?.toIso8601String(),
      'status': status,
      'youtubeBroadcastId': youtubeBroadcastId,
      'youtubeEmbedUrl': youtubeEmbedUrl,
      'youtubeStreamKey': youtubeStreamKey,
      'youtubeStreamUrl': youtubeStreamUrl,
      'youtubeVideoId': youtubeVideoId,
    };
  }
}

class ClassInfo {
  final String id;
  final String name;

  ClassInfo({required this.id, required this.name});

  factory ClassInfo.fromJson(Map<String, dynamic> json) {
    return ClassInfo(id: json['_id'] ?? '', name: json['name'] ?? '');
  }

  Map<String, dynamic> toJson() {
    return {'_id': id, 'name': name};
  }
}

class TeacherInfo {
  final String id;
  final String name;
  final String phone;

  TeacherInfo({required this.id, required this.name, required this.phone});

  factory TeacherInfo.fromJson(Map<String, dynamic> json) {
    return TeacherInfo(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'_id': id, 'name': name, 'phone': phone};
  }
}
