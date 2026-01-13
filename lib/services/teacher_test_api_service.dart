import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/teacher_test_model.dart';

class TeacherTestApiService {
  static Future<TeacherTestListResponse> fetchTeacherTests(String token) async {
    final url = Uri.parse(
      'http://tourpicker.sohail.codes/api/test/teacher/tests',
    );
    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    if (response.statusCode == 200) {
      return TeacherTestListResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch teacher tests: ${response.body}');
    }
  }
}
