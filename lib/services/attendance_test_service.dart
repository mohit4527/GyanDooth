import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/session_manager.dart';

class AttendanceTestService {
  static const String baseUrl = 'https://tourpicker.sohail.codes/api';

  // 🧪 Test student attendance API directly
  static Future<void> testStudentAttendanceAPI() async {
    print('🧪 TEST: Starting student attendance API test');

    final testStudentIds = [
      '68b95fc7c414efd6cb00cab9', // From your curl
      '68b979b526e4c20f92cdb282', // Current student
      '690c8c79338800e171b7dda9', // Default student
    ];

    for (String studentId in testStudentIds) {
      print('\\n🧪 Testing studentId: $studentId');

      try {
        final String? token = await SessionManager.getUserToken();
        if (token == null) {
          print('❌ No token found');
          continue;
        }

        final url = '$baseUrl/attendance/student/$studentId';
        print('🧪 Making GET request to: $url');

        final response = await http.get(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );

        print('🧪 Response Status: ${response.statusCode}');
        print('🧪 Response Body: ${response.body}');

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          print('✅ SUCCESS! Data structure:');
          print('   - attendance: ${data['attendance']?.length ?? 0} records');
          print(
            '   - stats: ${data['stats'] != null ? "Available" : "Not available"}',
          );

          if (data['attendance'] != null &&
              (data['attendance'] as List).isNotEmpty) {
            final firstRecord = data['attendance'][0];
            print(
              '   - First record: ${firstRecord['date']} - ${firstRecord['present'] ? "Present" : "Absent"}',
            );
          }

          // This studentId works!
          print('🎉 WORKING STUDENT ID FOUND: $studentId');
          break;
        } else {
          print('❌ Failed: ${response.body}');
        }
      } catch (e) {
        print('❌ Error with $studentId: $e');
      }
    }
  }

  // 🧪 Test with specific curl studentId
  static Future<Map<String, dynamic>?> testCurlStudentId() async {
    print('🧪 TEST: Testing with curl studentId: 68b95fc7c414efd6cb00cab9');

    try {
      final String? token = await SessionManager.getUserToken();
      if (token == null) {
        print('❌ No token found');
        return null;
      }

      final url = '$baseUrl/attendance/student/68b95fc7c414efd6cb00cab9';
      print('🧪 Making GET request to: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('🧪 Curl Test Response Status: ${response.statusCode}');
      print('🧪 Curl Test Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ CURL STUDENT ID WORKS!');
        return data;
      } else {
        print('❌ Curl student ID failed: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Error testing curl student ID: $e');
      return null;
    }
  }
}
