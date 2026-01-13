import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/student_class_model.dart';
import 'session_manager.dart';

class TeacherClassApiService {
  static Future<List<StudentClassModel>> fetchTeacherClasses() async {
    final token = await SessionManager.getUserToken();
    final url = Uri.parse(
      'http://tourpicker.sohail.codes/api/classeroom/teacher',
    );
    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['classes'] as List)
          .map((e) => StudentClassModel.fromJson(e))
          .toList();
    } else {
      throw Exception('Failed to fetch teacher classes: ${response.body}');
    }
  }
}
