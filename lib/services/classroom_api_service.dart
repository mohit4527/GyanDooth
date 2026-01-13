import 'dart:io';
import 'package:dio/dio.dart';
import '../services/session_manager.dart';

class ClassroomApiService {
  final Dio _dio = Dio();
  final String baseUrl = 'http://tourpicker.sohail.codes/api/classeroom';

  Future<bool> scheduleClass({
    required String title,
    required String description,
    required String subject,
    required List<String> students,
    required String liveLink,
    required DateTime startTime,
    required int duration,
    File? attachment,
  }) async {
    try {
      final token = await SessionManager.getUserToken();
      final formData = FormData.fromMap({
        'title': title,
        'description': description,
        'subject': subject,
        'students': students,
        'liveLink': liveLink,
        'startTime': startTime.toUtc().toIso8601String(),
        'duration': duration.toString(),
        if (attachment != null)
          'attachments': await MultipartFile.fromFile(attachment.path),
      });
      final response = await _dio.post(
        baseUrl,
        data: formData,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      print("Response Status: ${response.statusCode}");
      print("Response Data: ${response.data}");
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}
