import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/test_result_model.dart';

class TestResultApiService {
  static Future<TestResultListResponse> fetchTestResults(
    String studentId,
  ) async {
    final url = Uri.parse(
      'http://tourpicker.sohail.codes/api/test/student/$studentId/results',
    );
    final response = await http.get(
      url,
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      return TestResultListResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch test results: ${response.body}');
    }
  }
}
