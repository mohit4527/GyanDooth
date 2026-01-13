class Board {
  final String id;
  final String name;

  Board({required this.id, required this.name});

  factory Board.fromJson(Map<String, dynamic> json) {
    return Board(id: json['_id'] ?? '', name: json['name'] ?? '');
  }

  Map<String, dynamic> toJson() {
    return {'_id': id, 'name': name};
  }
}

class Teacher {
  final String id;
  final String name;
  final int exp;
  final List<String> subjects;
  final List<String> classes;
  final Board board;
  final String medium;
  final List<String> mode;
  final int fee;
  final int demoPrice; // 0 means free demo

  Teacher({
    required this.id,
    required this.name,
    required this.exp,
    required this.subjects,
    required this.classes,
    required this.board,
    required this.medium,
    required this.mode,
    required this.fee,
    required this.demoPrice,
  });

  factory Teacher.fromJson(Map<String, dynamic> json) {
    // Helper function to convert string or list to List<String>
    List<String> parseStringOrList(dynamic value) {
      if (value == null) return [];
      if (value is String) return value.isEmpty ? [] : [value];
      if (value is List) return value.map((e) => e.toString()).toList();
      return [];
    }

    return Teacher(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      exp: json['exp'] ?? 0,
      subjects: parseStringOrList(json['subjects']),
      classes: parseStringOrList(json['classes']),
      board: Board.fromJson(json['board'] ?? {}),
      medium: json['medium'] ?? '',
      mode: parseStringOrList(json['mode']),
      fee: json['fee'] ?? 0,
      demoPrice: json['demoPrice'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'exp': exp,
      'subjects': subjects,
      'classes': classes,
      'board': board.toJson(),
      'medium': medium,
      'mode': mode,
      'fee': fee,
      'demoPrice': demoPrice,
    };
  }

  // Helper methods
  bool get isOnline => mode.contains('Online');
  bool get isOffline => mode.contains('Offline');
  String get subjectsString => subjects.join(', ');
  String get classesString => classes.join(', ');
  String get modeString => mode.join(', ');
  bool get isFreeDemo => demoPrice == 0;
  String get demoPriceString => isFreeDemo ? 'Free' : '₹$demoPrice';
}

class TeachersResponse {
  final bool success;
  final int count;
  final List<Teacher> teachers;

  TeachersResponse({
    required this.success,
    required this.count,
    required this.teachers,
  });

  factory TeachersResponse.fromJson(Map<String, dynamic> json) {
    return TeachersResponse(
      success: json['success'] ?? false,
      count: json['count'] ?? 0,
      teachers:
          (json['teachers'] as List<dynamic>?)
              ?.map((teacherJson) => Teacher.fromJson(teacherJson))
              .toList() ??
          [],
    );
  }
}
