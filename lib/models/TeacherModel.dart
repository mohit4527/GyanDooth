import 'package:equatable/equatable.dart';

class TeacherProfile extends Equatable {
  final String? id;
  final String? name;
  final int? exp;
  final List<String>? subjects;
  final String? phone;
  final List<String>? classes;
  final String? board;
  final String? medium;
  final List<String>? mode;
  final int? fee;
  final String? demoPolicy;
  final String? verification;
  final int? earnings;
  final bool? adminVerified;
  final bool? isVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TeacherProfile({
    this.id,
    this.name,
    this.exp,
    this.subjects,
    this.phone,
    this.classes,
    this.board,
    this.medium,
    this.mode,
    this.fee,
    this.demoPolicy,
    this.verification,
    this.earnings,
    this.adminVerified,
    this.isVerified,
    this.createdAt,
    this.updatedAt,
  });

  factory TeacherProfile.fromJson(Map<String, dynamic> json) {
    return TeacherProfile(
      id: json["_id"],
      name: json["name"],
      exp: json["exp"],
      subjects: _parseStringList(json["subjects"]),
      phone: json["phone"],
      classes: _parseStringList(json["classes"]),
      board: json["board"],
      medium: json["medium"],
      mode: _parseStringList(json["mode"]),
      fee: json["fee"],
      demoPolicy: json["demoPolicy"],
      verification: json["verification"],
      earnings: json["earnings"],
      adminVerified: json["adminVerified"],
      isVerified: json["isVerified"],
      createdAt: json["createdAt"] != null
          ? DateTime.tryParse(json["createdAt"])
          : null,
      updatedAt: json["updatedAt"] != null
          ? DateTime.tryParse(json["updatedAt"])
          : null,
    );
  }

  /// Helper method to parse a field that might be a List or a String
  static List<String>? _parseStringList(dynamic value) {
    if (value == null) return null;
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String) {
      // If it's a comma-separated string, split it
      if (value.contains(',')) {
        return value
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      // Single value string
      return value.isNotEmpty ? [value] : null;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    exp,
    subjects,
    phone,
    classes,
    board,
    medium,
    mode,
    fee,
    demoPolicy,
    verification,
    earnings,
    adminVerified,
    isVerified,
    createdAt,
    updatedAt,
  ];
}
