class TeacherDashboard {
  final String message;
  final int totalStudents;
  final int totalEarnings;
  final String avgFeePerStudent;
  final List<TeacherStudent> students;

  TeacherDashboard({
    required this.message,
    required this.totalStudents,
    required this.totalEarnings,
    required this.avgFeePerStudent,
    required this.students,
  });

  factory TeacherDashboard.fromJson(Map<String, dynamic> json) {
    return TeacherDashboard(
      message: json['message'] ?? '',
      totalStudents: json['totalStudents'] ?? 0,
      totalEarnings: json['totalEarnings'] ?? 0,
      avgFeePerStudent: json['avgFeePerStudent']?.toString() ?? '0.00',
      students: (json['students'] as List<dynamic>? ?? [])
          .map((e) => TeacherStudent.fromJson(e))
          .toList(),
    );
  }
}

class TeacherStudent {
  final String id;
  final String name;
  final String classId;
  final String boardId;
  final String? bookingId; // Add booking ID for attendance tracking
  final int? fee; // Monthly fee amount
  final String? paymentStatus; // 'paid', 'pending', 'completed'
  final String? bookingType; // 'demo' or 'full'

  TeacherStudent({
    required this.id,
    required this.name,
    required this.classId,
    required this.boardId,
    this.bookingId,
    this.fee,
    this.paymentStatus,
    this.bookingType,
  });

  factory TeacherStudent.fromJson(Map<String, dynamic> json) {
    return TeacherStudent(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      classId: json['class'] ?? '',
      boardId: json['board'] ?? '',
      bookingId: json['bookingId'] ?? json['booking_id'] ?? json['booking'],
      fee: json['fee'] ?? json['monthlyFee'] ?? json['amount'],
      paymentStatus:
          json['paymentStatus'] ?? json['payment_status'] ?? 'pending',
      bookingType: json['bookingType'] ?? json['booking_type'] ?? 'full',
    );
  }
}
