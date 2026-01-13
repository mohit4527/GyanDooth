import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/session_manager.dart';

class FeedbackService {
  static const String baseUrl = 'https://tourpicker.sohail.codes/api';

  // 🔧 Debug method to check service configuration
  static void debugServiceInfo() {
    print('🔧🔧🔧 DEBUG: FeedbackService Configuration');
    print('🔧 DEBUG: baseUrl: $baseUrl');
    print('🔧 DEBUG: Current time: ${DateTime.now()}');
    print('🔧 DEBUG: Service initialized');
  }

  // 📝 Send Student Feedback to Admin
  static Future<Map<String, dynamic>> sendStudentFeedback({
    required String feedback,
  }) async {
    print('🔥🔥🔥 DEBUG: FeedbackService.sendStudentFeedback() STARTED');
    print('🔥 DEBUG: feedback parameter: "$feedback"');
    print('🔥 DEBUG: feedback length: ${feedback.length}');
    print('🔥 DEBUG: Current time: ${DateTime.now()}');

    try {
      print('🔥 DEBUG: About to get student ID from SessionManager...');
      // Get student ID from session
      final String? studentId = await SessionManager.getUserId();
      print('🔥 DEBUG: SessionManager.getUserId() returned: $studentId');
      print('🔥 DEBUG: studentId type: ${studentId.runtimeType}');

      if (studentId == null) {
        print('❌❌❌ DEBUG: No student ID found - authentication required');
        throw Exception('Authentication required - no student ID found');
      }

      final url = '$baseUrl/feedback';
      print('🔥 DEBUG: Constructed URL: $url');
      print('🔥 DEBUG: baseUrl: $baseUrl');

      final body = {
        'senderId': studentId,
        'senderType': 'Student',
        'feedback': feedback,
      };

      print('🔥 DEBUG: Request body object: $body');
      print('🔥 DEBUG: Request body JSON: ${json.encode(body)}');
      print('🔥 DEBUG: About to make HTTP POST request...');

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      print('🔥🔥🔥 DEBUG: HTTP POST request completed!');
      print('🔥 DEBUG: Response received at: ${DateTime.now()}');
      print('🔥 DEBUG: Response status code: ${response.statusCode}');
      print('🔥 DEBUG: Response headers: ${response.headers}');
      print('🔥 DEBUG: Response body: ${response.body}');
      print('🔥 DEBUG: Response body length: ${response.body.length}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅✅✅ DEBUG: Success status code received!');
        final responseData = json.decode(response.body);
        print('✅ DEBUG: Student feedback sent successfully!');
        print('📝 DEBUG: Parsed response data: $responseData');
        print('🔥🔥🔥 DEBUG: sendStudentFeedback() COMPLETED SUCCESSFULLY');
        return responseData;
      } else {
        print('❌❌❌ DEBUG: Failed to send student feedback - bad status code');
        print('📝 DEBUG: Status: ${response.statusCode}');
        print('📝 DEBUG: Error body: ${response.body}');

        try {
          final errorData = json.decode(response.body);
          final errorMessage =
              errorData['message'] ?? 'Failed to send feedback';
          print('🔥 DEBUG: Parsed error message: $errorMessage');
          throw Exception('Error ${response.statusCode}: $errorMessage');
        } catch (jsonError) {
          print('🔥 DEBUG: Failed to parse error response as JSON: $jsonError');
          throw Exception('Error ${response.statusCode}: ${response.body}');
        }
      }
    } catch (e) {
      print('❌ DEBUG: Exception in sendStudentFeedback: $e');
      rethrow;
    }
  }

  // 👩‍🏫 Send Teacher Feedback to Admin
  static Future<Map<String, dynamic>> sendTeacherFeedback({
    required String feedback,
  }) async {
    print('🔥🔥🔥 DEBUG: FeedbackService.sendTeacherFeedback() STARTED');
    print('🔥 DEBUG: feedback parameter: "$feedback"');
    print('🔥 DEBUG: feedback length: ${feedback.length}');
    print('🔥 DEBUG: Current time: ${DateTime.now()}');

    try {
      print('🔥 DEBUG: About to get teacher ID from SessionManager...');
      // Get teacher ID from session
      final String? teacherId = await SessionManager.getUserId();
      print('🔥 DEBUG: SessionManager.getUserId() returned: $teacherId');
      print('🔥 DEBUG: teacherId type: ${teacherId.runtimeType}');

      if (teacherId == null) {
        print('❌❌❌ DEBUG: No teacher ID found - authentication required');
        throw Exception('Authentication required - no teacher ID found');
      }

      final url = '$baseUrl/feedback';
      print('🔥 DEBUG: Constructed URL: $url');
      print('🔥 DEBUG: baseUrl: $baseUrl');

      final body = {
        'senderId': teacherId,
        'senderType': 'Teacher',
        'feedback': feedback,
      };

      print('🔥 DEBUG: Request body object: $body');
      print('🔥 DEBUG: Request body JSON: ${json.encode(body)}');
      print('🔥 DEBUG: About to make HTTP POST request...');
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      print('🔥🔥🔥 DEBUG: HTTP POST request completed!');
      print('🔥 DEBUG: Response received at: ${DateTime.now()}');
      print('🔥 DEBUG: Response status code: ${response.statusCode}');
      print('🔥 DEBUG: Response headers: ${response.headers}');
      print('🔥 DEBUG: Response body: ${response.body}');
      print('🔥 DEBUG: Response body length: ${response.body.length}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅✅✅ DEBUG: Success status code received!');
        final responseData = json.decode(response.body);
        print('✅ DEBUG: Teacher feedback sent successfully!');
        print('📝 DEBUG: Parsed response data: $responseData');
        print('🔥🔥🔥 DEBUG: sendTeacherFeedback() COMPLETED SUCCESSFULLY');
        return responseData;
      } else {
        print('❌❌❌ DEBUG: Failed to send teacher feedback - bad status code');
        print('📝 DEBUG: Status: ${response.statusCode}');
        print('📝 DEBUG: Error body: ${response.body}');

        try {
          final errorData = json.decode(response.body);
          final errorMessage =
              errorData['message'] ?? 'Failed to send feedback';
          print('🔥 DEBUG: Parsed error message: $errorMessage');
          throw Exception('Error ${response.statusCode}: $errorMessage');
        } catch (jsonError) {
          print('🔥 DEBUG: Failed to parse error response as JSON: $jsonError');
          throw Exception('Error ${response.statusCode}: ${response.body}');
        }
      }
    } catch (e) {
      print('❌❌❌ DEBUG: EXCEPTION in sendTeacherFeedback!');
      print('❌ DEBUG: Exception caught at: ${DateTime.now()}');
      print('❌ DEBUG: Exception object: $e');
      print('❌ DEBUG: Exception type: ${e.runtimeType}');
      print('❌ DEBUG: Exception toString(): ${e.toString()}');
      print('❌ DEBUG: Stack trace: ${StackTrace.current}');
      print(
        '🔥🔥🔥 DEBUG: sendTeacherFeedback() FAILED - rethrowing exception',
      );
      rethrow;
    }
  }

  // 📊 Send feedback with custom sender info (for testing)
  static Future<Map<String, dynamic>> sendCustomFeedback({
    required String senderId,
    required String senderType, // "Student" or "Teacher"
    required String feedback,
  }) async {
    print('📊 DEBUG: FeedbackService.sendCustomFeedback() called');
    print(
      '📊 DEBUG: senderId: $senderId, senderType: $senderType, feedback: $feedback',
    );

    try {
      final url = '$baseUrl/feedback';
      print('📊 DEBUG: Making POST request to: $url');

      final body = {
        'senderId': senderId,
        'senderType': senderType,
        'feedback': feedback,
      };

      print('📊 DEBUG: Request body: ${json.encode(body)}');

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      print('📊 DEBUG: Response status: ${response.statusCode}');
      print('📊 DEBUG: Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body);
        print('✅ DEBUG: Custom feedback sent successfully!');
        return responseData;
      } else {
        print('❌ DEBUG: Failed to send custom feedback');
        final errorData = json.decode(response.body);
        final errorMessage = errorData['message'] ?? 'Failed to send feedback';
        throw Exception('Error ${response.statusCode}: $errorMessage');
      }
    } catch (e) {
      print('❌ DEBUG: Exception in sendCustomFeedback: $e');
      rethrow;
    }
  }
}
