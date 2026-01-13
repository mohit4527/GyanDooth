// lib/models/freelance_classroom_model.dart

class FreelanceClassroom {
  final String id;
  final FreelanceTeacher? teacher;
  final String title;
  final String description;
  final int price;
  final String subject;
  final String medium;
  final DateTime startTime;
  final DateTime endTime;
  final FreelanceClass classInfo;
  final FreelanceBoard board;
  final List<String> purchasedStudents;
  final List<String> enrolledStudents;
  final String status;
  final String? channelName;
  final DateTime createdAt;
  final DateTime updatedAt;

  FreelanceClassroom({
    required this.id,
    this.teacher,
    required this.title,
    required this.description,
    required this.price,
    required this.subject,
    required this.medium,
    required this.startTime,
    required this.endTime,
    required this.classInfo,
    required this.board,
    required this.purchasedStudents,
    required this.enrolledStudents,
    required this.status,
    this.channelName,
    required this.createdAt,
    required this.updatedAt,
  });

  // ⭐ Parse backend time EXACTLY as-is (ignore timezone)
  static DateTime _parseRawTime(String timestamp) {
    final dt = DateTime.parse(timestamp);

    // If it's UTC, rebuild as local time WITHOUT timezone offset
    if (dt.isUtc) {
      return DateTime(
        dt.year,
        dt.month,
        dt.day,
        dt.hour,
        dt.minute,
        dt.second,
        dt.millisecond,
        dt.microsecond,
      );
    }

    return dt;
  }

  factory FreelanceClassroom.fromJson(Map<String, dynamic> json) {
    return FreelanceClassroom(
      id: json['_id'] ?? '',
      teacher: json['teacherId'] != null
          ? FreelanceTeacher.fromJson(json['teacherId'])
          : null,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      price: json['price'] ?? 0,
      subject: json['subject'] ?? '',
      medium: json['medium'] ?? '',
      
      // ⭐ NO UTC CONVERSION — raw time
      startTime: _parseRawTime(json['startTime']),
      endTime: _parseRawTime(json['endTime']),

      classInfo: FreelanceClass.fromJson(json['classId']),
      board: FreelanceBoard.fromJson(json['boardId']),
      purchasedStudents: List<String>.from(json['purchasedStudents'] ?? []),
      enrolledStudents: List<String>.from(json['enrolledStudents'] ?? []),
      status: json['status'] ?? 'Upcoming',
      channelName: json['channelName'],

      // Keep createdAt/updatedAt normal
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  // Helper getters
  String get formattedPrice => '₹$price';
  
  String get formattedDate {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dt = startTime;
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String get formattedTime {
    String formatTime(DateTime dt) {
      final hour = dt.hour > 12
          ? dt.hour - 12
          : (dt.hour == 0 ? 12 : dt.hour);
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '$hour:${dt.minute.toString().padLeft(2, '0')} $period';
    }
    return '${formatTime(startTime)} - ${formatTime(endTime)}';
  }

  Duration get duration => endTime.difference(startTime);
  
  String get formattedDuration {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  // ⭐ You compare with LOCAL NOW since time is no longer UTC
  bool get isLive {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }

  bool get isUpcoming {
    final now = DateTime.now();
    return now.isBefore(startTime);
  }

  bool get isCompleted {
    final now = DateTime.now();
    return now.isAfter(endTime);
  }

  String get actualStatus {
    if (isLive) return 'Ongoing';
    if (isUpcoming) return 'Upcoming';
    return 'Completed';
  }

  bool hasPurchased(String studentId) {
    return purchasedStudents.contains(studentId);
  }

  bool isEnrolled(String studentId) {
    return enrolledStudents.contains(studentId);
  }
}

class FreelanceTeacher {
  final String id;
  final String name;
  final String? email;

  FreelanceTeacher({
    required this.id,
    required this.name,
    this.email,
  });

  factory FreelanceTeacher.fromJson(Map<String, dynamic> json) {
    return FreelanceTeacher(
      id: json['_id'] ?? '',
      name: json['name'] ?? 'Unknown Teacher',
      email: json['email'],
    );
  }
}

class FreelanceClass {
  final String id;
  final String name;

  FreelanceClass({
    required this.id,
    required this.name,
  });

  factory FreelanceClass.fromJson(Map<String, dynamic> json) {
    return FreelanceClass(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
    );
  }
}

class FreelanceBoard {
  final String id;
  final String name;

  FreelanceBoard({
    required this.id,
    required this.name,
  });

  factory FreelanceBoard.fromJson(Map<String, dynamic> json) {
    return FreelanceBoard(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
    );
  }
}
