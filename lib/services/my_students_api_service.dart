import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/my_student_model.dart';

class MyStudentsApiService {
  static Future<List<MyStudent>> fetchMyStudents(String token) async {
    final url = Uri.parse(
      'http://tourpicker.sohail.codes/api/teachers/my-students',
    );
    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    print("Response Status: ${response.statusCode}");
    print("Response Body: ${response.body}");
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return (data['students'] as List)
          .map((e) => MyStudent.fromJson(e))
          .toList();
    } else {
      throw Exception('Failed to fetch students: ${response.body}');
    }
  }
}
