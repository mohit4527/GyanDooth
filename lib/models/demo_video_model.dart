import 'package:equatable/equatable.dart';

class DemoVideoRequest extends Equatable {
  final String title;
  final String duration;
  final String description;

  const DemoVideoRequest({
    required this.title,
    required this.duration,
    required this.description,
  });

  Map<String, dynamic> toJson() {
    return {'title': title, 'duration': duration, 'description': description};
  }

  @override
  List<Object?> get props => [title, duration, description];
}

class DemoVideo extends Equatable {
  final String? id;
  final String? teacherId;
  final String title;
  final String duration;
  final String description;
  final String? videoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DemoVideo({
    this.id,
    this.teacherId,
    required this.title,
    required this.duration,
    required this.description,
    this.videoUrl,
    this.createdAt,
    this.updatedAt,
  });

  factory DemoVideo.fromJson(Map<String, dynamic> json) {
    return DemoVideo(
      id: json["_id"],
      teacherId: json["teacherId"],
      title: json["title"] ?? '',
      duration: json["duration"] ?? '',
      description: json["description"] ?? '',
      videoUrl: json["videoUrl"],
      createdAt: json["createdAt"] != null
          ? DateTime.tryParse(json["createdAt"])
          : null,
      updatedAt: json["updatedAt"] != null
          ? DateTime.tryParse(json["updatedAt"])
          : null,
    );
  }

  @override
  List<Object?> get props => [
    id,
    teacherId,
    title,
    duration,
    description,
    videoUrl,
    createdAt,
    updatedAt,
  ];
}

class DemoVideoResponse extends Equatable {
  final String? message;
  final DemoVideo? demo;

  const DemoVideoResponse({this.message, this.demo});

  factory DemoVideoResponse.fromJson(Map<String, dynamic> json) {
    return DemoVideoResponse(
      message: json["message"],
      demo: json["demo"] != null ? DemoVideo.fromJson(json["demo"]) : null,
    );
  }

  @override
  List<Object?> get props => [message, demo];
}

class DemoVideoListResponse extends Equatable {
  final String? message;
  final List<DemoVideo>? demos;
  final int? count;

  const DemoVideoListResponse({this.message, this.demos, this.count});

  factory DemoVideoListResponse.fromJson(Map<String, dynamic> json) {
    return DemoVideoListResponse(
      message: json["message"],
      demos: (json["demos"] as List?)
          ?.map((e) => DemoVideo.fromJson(e))
          .toList(),
      count: json["count"],
    );
  }

  @override
  List<Object?> get props => [message, demos, count];
}
