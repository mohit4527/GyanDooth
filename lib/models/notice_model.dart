import 'package:equatable/equatable.dart';

class Board extends Equatable {
  final String id;
  final String name;

  const Board({required this.id, required this.name});

  factory Board.fromJson(Map<String, dynamic> json) {
    return Board(id: json["_id"] ?? '', name: json["name"] ?? '');
  }

  @override
  List<Object?> get props => [id, name];
}

class ClassInfo extends Equatable {
  final String id;
  final String name;

  const ClassInfo({required this.id, required this.name});

  factory ClassInfo.fromJson(Map<String, dynamic> json) {
    return ClassInfo(id: json["_id"] ?? '', name: json["name"] ?? '');
  }

  @override
  List<Object?> get props => [id, name];
}

class NoticeModel extends Equatable {
  final String id;
  final String title;
  final String when;
  final String tag;
  final String url;
  final Board? board;
  final ClassInfo? classInfo;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const NoticeModel({
    required this.id,
    required this.title,
    required this.when,
    required this.tag,
    required this.url,
    this.board,
    this.classInfo,
    this.createdAt,
    this.updatedAt,
  });

  factory NoticeModel.fromJson(Map<String, dynamic> json) {
    return NoticeModel(
      id: json["_id"] ?? '',
      title: json["title"] ?? '',
      when: json["when"] ?? '',
      tag: json["tag"] ?? '',
      url: json["url"] ?? '',
      board: json["boardId"] != null ? Board.fromJson(json["boardId"]) : null,
      classInfo: json["classId"] != null
          ? ClassInfo.fromJson(json["classId"])
          : null,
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
    title,
    when,
    tag,
    url,
    board,
    classInfo,
    createdAt,
    updatedAt,
  ];
}

class NoticeResponse extends Equatable {
  final int count;
  final List<NoticeModel> notices;

  const NoticeResponse({required this.count, required this.notices});

  factory NoticeResponse.fromJson(Map<String, dynamic> json) {
    return NoticeResponse(
      count: json["count"] ?? 0,
      notices:
          (json["notices"] as List?)
              ?.map((e) => NoticeModel.fromJson(e))
              .toList() ??
          [],
    );
  }

  @override
  List<Object?> get props => [count, notices];
}
