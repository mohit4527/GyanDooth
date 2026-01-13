class LiveYouTubeClass {
  final String id;
  final String teacherId;
  final String teacherName;
  final String subject;
  final String topic;
  final String youtubeUrl;
  final String thumbnailUrl;
  final DateTime startTime;
  final DateTime? endTime;
  final bool isActive;
  final String description;
  final List<String> tags;
  final String difficulty; // beginner, intermediate, advanced
  final int expectedDuration; // in minutes
  final bool requiresSubscription;
  final String subscriptionType; // premium, basic, free
  final int viewerCount;
  final DateTime createdAt;

  LiveYouTubeClass({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.subject,
    required this.topic,
    required this.youtubeUrl,
    required this.thumbnailUrl,
    required this.startTime,
    this.endTime,
    required this.isActive,
    required this.description,
    required this.tags,
    required this.difficulty,
    required this.expectedDuration,
    required this.requiresSubscription,
    required this.subscriptionType,
    this.viewerCount = 0,
    required this.createdAt,
  });

  factory LiveYouTubeClass.fromJson(Map<String, dynamic> json) {
    return LiveYouTubeClass(
      id: json['id'] ?? '',
      teacherId: json['teacher_id'] ?? '',
      teacherName: json['teacher_name'] ?? '',
      subject: json['subject'] ?? '',
      topic: json['topic'] ?? '',
      youtubeUrl: json['youtube_url'] ?? '',
      thumbnailUrl: json['thumbnail_url'] ?? '',
      startTime: DateTime.parse(
        json['start_time'] ?? DateTime.now().toIso8601String(),
      ),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'])
          : null,
      isActive: json['is_active'] ?? false,
      description: json['description'] ?? '',
      tags: List<String>.from(json['tags'] ?? []),
      difficulty: json['difficulty'] ?? 'beginner',
      expectedDuration: json['expected_duration'] ?? 60,
      requiresSubscription: json['requires_subscription'] ?? true,
      subscriptionType: json['subscription_type'] ?? 'premium',
      viewerCount: json['viewer_count'] ?? 0,
      createdAt: DateTime.parse(
        json['created_at'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'teacher_name': teacherName,
      'subject': subject,
      'topic': topic,
      'youtube_url': youtubeUrl,
      'thumbnail_url': thumbnailUrl,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'is_active': isActive,
      'description': description,
      'tags': tags,
      'difficulty': difficulty,
      'expected_duration': expectedDuration,
      'requires_subscription': requiresSubscription,
      'subscription_type': subscriptionType,
      'viewer_count': viewerCount,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // Helper methods
  bool get isLive =>
      isActive &&
      DateTime.now().isAfter(startTime) &&
      (endTime == null || DateTime.now().isBefore(endTime!));

  bool get isUpcoming => DateTime.now().isBefore(startTime);

  bool get isEnded => endTime != null && DateTime.now().isAfter(endTime!);

  String get status {
    if (isLive) return 'LIVE';
    if (isUpcoming) return 'UPCOMING';
    if (isEnded) return 'ENDED';
    return 'INACTIVE';
  }

  String get formattedDuration =>
      '${expectedDuration ~/ 60}h ${expectedDuration % 60}m';
}

class LiveYouTubeClassResponse {
  final bool success;
  final List<LiveYouTubeClass> liveClasses;
  final String? message;
  final int totalCount;

  LiveYouTubeClassResponse({
    required this.success,
    required this.liveClasses,
    this.message,
    this.totalCount = 0,
  });

  factory LiveYouTubeClassResponse.fromJson(Map<String, dynamic> json) {
    return LiveYouTubeClassResponse(
      success: json['success'] ?? false,
      liveClasses:
          (json['live_classes'] as List?)
              ?.map((item) => LiveYouTubeClass.fromJson(item))
              .toList() ??
          [],
      message: json['message'],
      totalCount: json['total_count'] ?? 0,
    );
  }
}

// Student subscription model
class StudentSubscription {
  final String id;
  final String studentId;
  final String subscriptionType; // free, basic, premium
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final List<String> allowedSubjects;
  final Map<String, dynamic> features;

  StudentSubscription({
    required this.id,
    required this.studentId,
    required this.subscriptionType,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    required this.allowedSubjects,
    required this.features,
  });

  factory StudentSubscription.fromJson(Map<String, dynamic> json) {
    return StudentSubscription(
      id: json['id'] ?? '',
      studentId: json['student_id'] ?? '',
      subscriptionType: json['subscription_type'] ?? 'free',
      startDate: DateTime.parse(
        json['start_date'] ?? DateTime.now().toIso8601String(),
      ),
      endDate: DateTime.parse(
        json['end_date'] ??
            DateTime.now().add(Duration(days: 30)).toIso8601String(),
      ),
      isActive: json['is_active'] ?? false,
      allowedSubjects: List<String>.from(json['allowed_subjects'] ?? []),
      features: Map<String, dynamic>.from(json['features'] ?? {}),
    );
  }

  bool get isValid => isActive && DateTime.now().isBefore(endDate);

  bool canAccessClass(LiveYouTubeClass liveClass) {
    if (!isValid) return false;
    if (!liveClass.requiresSubscription) return true;

    // Check subscription type hierarchy: free < basic < premium
    const subscriptionHierarchy = ['free', 'basic', 'premium'];
    int userLevel = subscriptionHierarchy.indexOf(subscriptionType);
    int requiredLevel = subscriptionHierarchy.indexOf(
      liveClass.subscriptionType,
    );

    return userLevel >= requiredLevel;
  }
}
