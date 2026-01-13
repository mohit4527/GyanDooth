import 'package:equatable/equatable.dart';

class Student extends Equatable {
  final String? id;
  final String? studentId;
  final String? name;
  final String? phone;
  final String? studentClass;
  final String? board;
  final String? medium;
  final String? pref;
  final int? budget;
  final String? address;
  final bool? isVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int? v;

  const Student({
    this.id,
    this.studentId,
    this.name,
    this.phone,
    this.studentClass,
    this.board,
    this.medium,
    this.pref,
    this.budget,
    this.address,
    this.isVerified,
    this.createdAt,
    this.updatedAt,
    this.v,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json["_id"] as String?,
      studentId: json["studentId"] as String?,
      name: json["name"] as String?,
      phone: json["phone"] as String?,
      studentClass: json["class"] as String?,
      board: json["board"] as String?,
      medium: json["medium"] as String?,
      pref: json["pref"] as String?,
      budget: json["budget"] as int?,
      address: json["address"] as String?,
      isVerified: json["isVerified"] as bool?,
      createdAt: json["createdAt"] != null
          ? DateTime.parse(json["createdAt"])
          : null,
      updatedAt: json["updatedAt"] != null
          ? DateTime.parse(json["updatedAt"])
          : null,
      v: json["__v"] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "_id": id,
      "studentId": studentId,
      "name": name,
      "phone": phone,
      "class": studentClass,
      "board": board,
      "medium": medium,
      "pref": pref,
      "budget": budget,
      "address": address,
      "isVerified": isVerified,
      "createdAt": createdAt?.toIso8601String(),
      "updatedAt": updatedAt?.toIso8601String(),
      "__v": v,
    };
  }

  @override
  List<Object?> get props => [
    id,
    studentId,
    name,
    phone,
    studentClass,
    board,
    medium,
    pref,
    budget,
    address,
    isVerified,
    createdAt,
    updatedAt,
    v,
  ];
}
