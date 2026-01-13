import 'dart:convert';
import 'package:http/http.dart' as http;

Future<bool> uploadTestResult({
  required String testId,
  required String token,
  required String studentId,
  required int marks,
  required String feedback,
}) async {
  print(
    'Uploading test result for testId: $testId, studentId: $studentId, marks: $marks',
  );
  final url = Uri.parse(
    'http://tourpicker.sohail.codes/api/test/$testId/grade',
  );
  final response = await http.post(
    url,
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'studentId': studentId,
      'marks': marks,
      'feedback': feedback,
    }),
  );
  print('Response status: ${response.statusCode}');
  print('Response body: ${response.body}');
  if (response.statusCode == 200 || response.statusCode == 201) {
    return true;
  } else {
    return false;
  }
}
