import '../../../../core/enums.dart';

/// Represents a participant connected in the room
class ConnectedUser {
  final int uid; // Agora UID
  final String userId;
  final String userName;
  final UserRole role;
  final DateTime joinTime;
  bool isVideoEnabled;
  bool isAudioEnabled;

  ConnectedUser({
    required this.uid,
    required this.userId,
    required this.userName,
    required this.role,
    required this.joinTime,
    this.isVideoEnabled = true,
    this.isAudioEnabled = true,
  });

  ConnectedUser copyWith({
    int? uid,
    String? userId,
    String? userName,
    UserRole? role,
    DateTime? joinTime,
    bool? isVideoEnabled,
    bool? isAudioEnabled,
  }) => ConnectedUser(
    uid: uid ?? this.uid,
    userId: userId ?? this.userId,
    userName: userName ?? this.userName,
    role: role ?? this.role,
    joinTime: joinTime ?? this.joinTime,
    isVideoEnabled: isVideoEnabled ?? this.isVideoEnabled,
    isAudioEnabled: isAudioEnabled ?? this.isAudioEnabled,
  );

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'userId': userId,
    'userName': userName,
    'role': role.name,
    'joinTime': joinTime.millisecondsSinceEpoch,
    'isVideoEnabled': isVideoEnabled,
    'isAudioEnabled': isAudioEnabled,
  };

  factory ConnectedUser.fromJson(Map<String, dynamic> json) => ConnectedUser(
    uid: json['uid'],
    userId: json['userId'],
    userName: json['userName'],
    role: UserRole.values.firstWhere((e) => e.name == json['role']),
    joinTime: DateTime.fromMillisecondsSinceEpoch(json['joinTime']),
    isVideoEnabled: json['isVideoEnabled'] ?? true,
    isAudioEnabled: json['isAudioEnabled'] ?? true,
  );
}
