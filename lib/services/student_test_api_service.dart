import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/student_test_model.dart';

class StudentTestApiService {
  static Future<StudentTestListResponse> fetchStudentTests(
    String studentId,
  ) async {
    final url = Uri.parse(
      'http://tourpicker.sohail.codes/api/test/student/$studentId',
    );
    final response = await http.get(
      url,
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      return StudentTestListResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch student tests: \\n${response.body}');
    }
  }
}
