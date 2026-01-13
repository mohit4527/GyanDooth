import 'package:equatable/equatable.dart';

class TeacherDemo extends Equatable {
  final String? id;
  final String? title;
  final String? duration;
  final String? description;
  final String? videoUrl;

  const TeacherDemo({
    this.id,
    this.title,
    this.duration,
    this.description,
    this.videoUrl,
  });

  factory TeacherDemo.fromJson(Map<String, dynamic> json) {
    return TeacherDemo(
      id: json["_id"],
      title: json["title"],
      duration: json["duration"],
      description: json["description"],
      videoUrl: json["videoUrl"],
    );
  }

  @override
  List<Object?> get props => [id, title, duration, description, videoUrl];
}
