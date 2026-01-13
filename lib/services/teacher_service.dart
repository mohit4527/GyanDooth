import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/session_manager.dart';

class TeacherService {
  static const String baseUrl = 'http://tourpicker.sohail.codes/api';

  // Get all students of the teacher
  static Future<List<Map<String, dynamic>>> getMyStudents() async {
    try {
      print('📚 === FETCHING TEACHER\'S STUDENTS ===');

      // Get the stored login token
      final token = await SessionManager.getUserToken();
      if (token == null || token.isEmpty) {
        print('❌ No teacher token found');
        throw Exception('Authentication token not found');
      }

      print('🔑 Using teacher token for API call');
      print('🔐 Token: $token');
      print('🌐 API URL: $baseUrl/teachers/my-students');

      final response = await http.get(
        Uri.parse('$baseUrl/teachers/my-students'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('📡 API Response Status: ${response.statusCode}');
      print('📡 API Response Body: ${response.body}');
      print('🔍 === RAW RESPONSE ANALYSIS ===');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        // 🔥 DEBUG: Print entire response to see structure
        print('📦 Full Response Type: ${responseData.runtimeType}');
        if (responseData is Map) {
          print('📦 Response Keys: ${responseData.keys.toList()}');
          print('📦 Full Response Data: ${json.encode(responseData)}');
        }

        // Handle different possible response structures
        List<dynamic> studentsData;
        if (responseData is Map) {
          // If response is wrapped (e.g., {"students": [...], "success": true})
          studentsData =
              responseData['students'] ??
              responseData['data'] ??
              responseData['result'] ??
              [];
        } else if (responseData is List) {
          // If response is direct array
          studentsData = responseData;
        } else {
          studentsData = [];
        }

        print('✅ Students data received: ${studentsData.length} students');

        // 🔥 DEBUG: Print first student's raw data to see all fields
        if (studentsData.isNotEmpty) {
          print('🔍 === FIRST STUDENT RAW DATA ===');
          print('📦 ${json.encode(studentsData[0])}');
          print(
            '🔍 Available fields: ${(studentsData[0] as Map<String, dynamic>).keys.toList()}',
          );
        }

        // Convert to standardized format
        final List<Map<String, dynamic>> students = studentsData.map((student) {
          if (student is Map<String, dynamic>) {
            // 🔥 CHECK ALL POSSIBLE BOOKING ID FIELDS
            final bookingId =
                student['bookingId'] ??
                student['booking_id'] ??
                student['booking'] ??
                student['_booking'] ??
                student['bookingID'] ??
                student['booking']?['_id'] ?? // If booking is object
                student['purchaseId'] ??
                student['purchase_id'] ??
                student['enrollmentId'] ??
                '';

            print('🔗 DEBUG: Student: ${student['name']}');
            print('   📦 Raw student data keys: ${student.keys.toList()}');
            print('   🆔 Extracted BookingID: "$bookingId"');

            return {
              'id': student['_id'] ?? student['id'] ?? '',
              'name': student['name'] ?? 'Unknown Student',
              'phone': student['phone'] ?? '',
              'email': student['email'] ?? '',
              'class': student['class'] ?? '',
              'subject': student['subject'] ?? '',
              'bookingId': bookingId,
              'fee':
                  student['fee'] ??
                  student['monthlyFee'] ??
                  student['amount'] ??
                  0,
              'paymentStatus':
                  student['paymentStatus'] ??
                  student['payment_status'] ??
                  'pending',
              'bookingType':
                  student['bookingType'] ?? student['booking_type'] ?? 'full',
            };
          }
          return {
            'id': '',
            'name': 'Unknown Student',
            'phone': '',
            'email': '',
            'class': '',
            'subject': '',
            'bookingId': '',
          };
        }).toList();

        print('📋 === STUDENTS LIST ===');
        for (var student in students) {
          print('👤 ${student['name']} (ID: ${student['id']})');
        }
        print('📋 === END STUDENTS LIST ===');

        return students;
      } else {
        print('❌ API Error: ${response.statusCode}');
        print('❌ Error Body: ${response.body}');
        throw Exception('Failed to fetch students: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 Exception in getMyStudents: $e');
      rethrow;
    }
  }

  // Test the API connection
  static Future<bool> testStudentsAPI() async {
    try {
      final students = await getMyStudents();
      print('✅ API Test Successful: ${students.length} students found');
      return true;
    } catch (e) {
      print('❌ API Test Failed: $e');
      return false;
    }
  }
}
