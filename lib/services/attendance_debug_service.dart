import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/session_manager.dart';

class AttendanceDebugService {
  static const String baseUrl = 'https://tourpicker.sohail.codes/api';

  // 🔍 Debug method to test different booking IDs
  static Future<void> findWorkingBookingId({
    required String studentId,
    required String teacherId,
    required String date,
  }) async {
    print('🔍 DEBUG: Testing different booking IDs...');

    final String? token = await SessionManager.getUserToken();
    if (token == null) {
      print('❌ No token found');
      return;
    }

    // Test different booking ID patterns
    final List<String> testBookingIds = [
      '68c0111e8f6539d2c4b2c61e', // Original
      '68b95fc7c414efd6cb00cab9', // Student pattern
      '68b73bad153351f58d2a6f6c', // Teacher pattern
      '6916bbc61823ecaf004b7031', // Current teacher ID
      '68b979b526e4c20f92cdb282', // Current student ID
      'test-booking-id-123',
      'default-booking-456',
    ];

    for (String bookingId in testBookingIds) {
      print('\\n🧪 Testing booking ID: $bookingId');

      try {
        final body = {
          'studentId': studentId,
          'teacherId': teacherId,
          'bookingId': bookingId,
          'date': date,
          'present': true,
        };

        final response = await http.post(
          Uri.parse('$baseUrl/attendance/mark'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode(body),
        );

        print('📊 Response Status: ${response.statusCode}');
        print('📊 Response Body: ${response.body}');

        if (response.statusCode == 200 || response.statusCode == 201) {
          print('✅ SUCCESS! Working booking ID found: $bookingId');
          break;
        } else {
          print('❌ Failed with: ${response.body}');
        }
      } catch (e) {
        print('❌ Error with $bookingId: $e');
      }
    }
  }
}
