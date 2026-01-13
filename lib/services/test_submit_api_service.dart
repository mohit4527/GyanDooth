import 'dart:convert';
import 'package:http/http.dart' as http;

class TestSubmitResponse {
  final String? message;
  final bool success;

  TestSubmitResponse({this.message, this.success = false});

  factory TestSubmitResponse.fromJson(Map<String, dynamic> json) {
    return TestSubmitResponse(
      message: json['message'],
      success: json['message'] != null,
    );
  }
}

class TestSubmitApiService {
  static Future<TestSubmitResponse> submitTestAnswer({
    required String testId,
    required String studentId,
    required String answerFilePath,
  }) async {
    final url = Uri.parse(
      'http://tourpicker.sohail.codes/api/test/$testId/submit',
    );
    final req = http.MultipartRequest('POST', url);
    req.fields['studentId'] = studentId;
    req.files.add(
      await http.MultipartFile.fromPath('answerFiles', answerFilePath),
    );
    final streamedResponse = await req.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return TestSubmitResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to submit test answer: ${response.body}');
    }
  }
}
