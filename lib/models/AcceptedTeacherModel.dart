import 'package:equatable/equatable.dart';
import 'TeacherDemoModel.dart';

class BoardInfo extends Equatable {
  final String? id;
  final String? name;

  const BoardInfo({this.id, this.name});

  factory BoardInfo.fromJson(Map<String, dynamic> json) {
    return BoardInfo(id: json["_id"], name: json["name"]);
  }

  @override
  List<Object?> get props => [id, name];
}

class AcceptedTeacher extends Equatable {
  final String? id;
  final String? name;
  final int? exp;
  final List<String>? subjects;
  final List<String>? classes;
  final BoardInfo? board;
  final String? medium;
  final List<String>? mode;
  final int? fee;
  final bool? adminVerified;
  final List<TeacherDemo>? demos;

  const AcceptedTeacher({
    this.id,
    this.name,
    this.exp,
    this.subjects,
    this.classes,
    this.board,
    this.medium,
    this.mode,
    this.fee,
    this.adminVerified,
    this.demos,
  });

  factory AcceptedTeacher.fromJson(Map<String, dynamic> json) {
    return AcceptedTeacher(
      id: json["_id"],
      name: json["name"],
      exp: json["exp"],
      subjects: (json["subjects"] as List?)?.map((e) => e.toString()).toList(),
      classes: (json["classes"] as List?)?.map((e) => e.toString()).toList(),
      board: json["board"] != null ? BoardInfo.fromJson(json["board"]) : null,
      medium: json["medium"],
      mode: (json["mode"] as List?)?.map((e) => e.toString()).toList(),
      fee: json["fee"],
      adminVerified: json["adminVerified"],
      demos: (json["demos"] as List?)
          ?.map((e) => TeacherDemo.fromJson(e))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    exp,
    subjects,
    classes,
    board,
    medium,
    mode,
    fee,
    adminVerified,
    demos,
  ];
}

class AcceptedTeachersResponse extends Equatable {
  final String? message;
  final int? count;
  final List<AcceptedTeacher>? teachers;

  const AcceptedTeachersResponse({this.message, this.count, this.teachers});

  factory AcceptedTeachersResponse.fromJson(Map<String, dynamic> json) {
    return AcceptedTeachersResponse(
      message: json["message"],
      count: json["count"],
      teachers: (json["teachers"] as List?)
          ?.map((e) => AcceptedTeacher.fromJson(e))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [message, count, teachers];
}
