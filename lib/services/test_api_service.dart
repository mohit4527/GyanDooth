import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/test_model.dart';

class TestApiService {
  static Future<TestUploadResponse> uploadTest({
    required String token,
    required TestUploadRequest request,
  }) async {
    final url = Uri.parse('http://tourpicker.sohail.codes/api/test');
    final req = http.MultipartRequest('POST', url);
    req.headers['Authorization'] = 'Bearer $token';
    req.fields['title'] = request.title;
    req.fields['description'] = request.description;
    req.fields['subject'] = request.subject;
    req.fields['date'] = request.date;
    req.fields['duration'] = request.duration;

    for (final id in request.assignedTo) {
      req.fields['assignedTo'] = id;
    }

    req.files.add(
      await http.MultipartFile.fromPath(
        'questionFiles',
        request.questionFilePath,
      ),
    );
    final streamedResponse = await req.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return TestUploadResponse.fromJson(
        response.body.isNotEmpty ? jsonDecode(response.body) : {},
      );
    } else {
      print("Exception: ${response.body}");
      throw Exception('Failed to upload test: ${response.body}');
    }
  }
}
