class MyStudent {
  final String id;
  final String name;
  final String phone;
  final String classId;
  final String boardId;

  MyStudent({
    required this.id,
    required this.name,
    required this.phone,
    required this.classId,
    required this.boardId,
  });

  factory MyStudent.fromJson(Map<String, dynamic> json) {
    return MyStudent(
      id: json['_id'],
      name: json['name'],
      phone: json['phone'],
      classId: json['class'],
      boardId: json['board'],
    );
  }
}

class MyStudentsResponse {
  final String message;
  final int count;
  final List<MyStudent> students;

  MyStudentsResponse({
    required this.message,
    required this.count,
    required this.students,
  });

  factory MyStudentsResponse.fromJson(Map<String, dynamic> json) {
    return MyStudentsResponse(
      message: json['message'],
      count: json['count'],
      students: (json['students'] as List)
          .map((e) => MyStudent.fromJson(e))
          .toList(),
    );
  }
}
