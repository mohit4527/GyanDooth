class YouTubeLivestreamResponse {
  final bool success;
  final int count;
  final List<YouTubeLivestream> streams;
  bool? hasActiveSubscription; // Subscription status from API
  Map<String, dynamic>? subscriptionData; // Subscription details from API

  YouTubeLivestreamResponse({
    required this.success,
    required this.count,
    required this.streams,
    this.hasActiveSubscription,
    this.subscriptionData,
  });

  factory YouTubeLivestreamResponse.fromJson(Map<String, dynamic> json) {
    // Parse subscription data if present
    bool? hasSubscription;
    Map<String, dynamic>? subData;

    if (json['subscription'] != null) {
      subData = Map<String, dynamic>.from(json['subscription']);
      hasSubscription =
          subData['isActive'] == true ||
          subData['active'] == true ||
          subData['status'] == 'active';
    }

    return YouTubeLivestreamResponse(
      success: json['success'] ?? false,
      count: json['count'] ?? 0,
      streams:
          (json['streams'] as List<dynamic>?)
              ?.map((stream) => YouTubeLivestream.fromJson(stream))
              .toList() ??
          [],
      hasActiveSubscription: hasSubscription,
      subscriptionData: subData,
    );
  }
}

class YouTubeLivestream {
  final String id;
  final String title;
  final String subject;
  final String medium;
  final String teacher;
  final DateTime scheduledStartTime;
  final DateTime scheduledEndTime;
  final String status;
  final bool isLive;
  final String youtubeEmbedUrl;
  final String youtubeVideoId;

  YouTubeLivestream({
    required this.id,
    required this.title,
    required this.subject,
    required this.medium,
    required this.teacher,
    required this.scheduledStartTime,
    required this.scheduledEndTime,
    required this.status,
    required this.isLive,
    required this.youtubeEmbedUrl,
    required this.youtubeVideoId,
  });

  factory YouTubeLivestream.fromJson(Map<String, dynamic> json) {
    return YouTubeLivestream(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      subject: json['subject'] ?? '',
      medium: json['medium'] ?? '',
      teacher: json['teacher'] ?? '',
      scheduledStartTime: DateTime.parse(json['scheduledStartTime']),
      scheduledEndTime: DateTime.parse(json['scheduledEndTime']),
      status: json['status'] ?? '',
      isLive: json['isLive'] ?? false,
      youtubeEmbedUrl: json['youtubeEmbedUrl'] ?? '',
      youtubeVideoId: json['youtubeVideoId'] ?? '',
    );
  }

  // Helper methods
  bool get isUpcoming => DateTime.now().isBefore(scheduledStartTime);
  bool get isEnded => DateTime.now().isAfter(scheduledEndTime);

  String get statusDisplay {
    if (isLive) return 'LIVE';
    if (isUpcoming) return 'UPCOMING';
    if (isEnded) return 'ENDED';
    return status.toUpperCase();
  }

  String get formattedDuration {
    final duration = scheduledEndTime.difference(scheduledStartTime);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    return hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m';
  }

  String get youtubeUrl => 'https://www.youtube.com/watch?v=$youtubeVideoId';
  String get thumbnailUrl =>
      'https://img.youtube.com/vi/$youtubeVideoId/maxresdefault.jpg';
}
