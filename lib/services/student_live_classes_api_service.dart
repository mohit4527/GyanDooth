import 'dart:convert';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:http/http.dart' as http;
import '../models/student_live_classes_model.dart';

class StudentLiveClassesApiService {
  static const String _baseUrl = 'http://tourpicker.sohail.codes/live-classes';

  static Future<StudentLiveClassesResponse> fetchStudentLiveClasses() async {
    try {
      final String? token = await SessionManager.getUserToken();
      final String? studentId = await SessionManager.getUserId();

      print('🔍 DEBUG: Token exists: ${token != null && token.isNotEmpty}');
      print('🔍 DEBUG: Student ID: $studentId');

      if (token == null || token.isEmpty) {
        throw Exception('Authentication token not found. Please login again.');
      }

      print('Fetching student live classes for student: $studentId'); // Debug

      // ALWAYS use the general endpoint and filter client-side
      // The student-specific endpoint doesn't exist on the server
      final String apiUrl = _baseUrl; // Always use general endpoint

      print('Student API URL (General Endpoint): $apiUrl'); // Debug

      final response = await http
          .get(
            Uri.parse(
              '$apiUrl?t=${DateTime.now().millisecondsSinceEpoch}',
            ), // Cache buster
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
              'Cache-Control': 'no-cache', // Prevent caching
            },
          )
          .timeout(const Duration(seconds: 15)); // Add timeout

      print(
        '🌐 Student live classes API response: ${response.statusCode}',
      ); // Debug
      print('📄 Response body length: ${response.body.length}'); // Debug

      if (response.body.isNotEmpty) {
        print(
          '📄 Response preview: ${response.body.substring(0, response.body.length > 200 ? 200 : response.body.length)}...',
        );
      }

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // Parse all classes and filter for this student
        final allClassesResponse = StudentLiveClassesResponse.fromJson(
          responseData,
        );
        print(
          '📄 Total classes received: ${allClassesResponse.liveClasses.length}',
        );

        // Filter classes where student is assigned or mode is 'all'
        final filteredClasses = allClassesResponse.liveClasses.where((
          liveClass,
        ) {
          // Check if student is in assignedStudents list
          if (liveClass.assignedStudents.isNotEmpty && studentId != null) {
            bool isAssigned = liveClass.assignedStudents.any(
              (student) =>
                  student.studentId == studentId || student.id == studentId,
            );
            if (isAssigned) {
              print(
                '✅ Student $studentId is assigned to class: ${liveClass.topic}',
              );
              return true;
            }
          }

          // If mode is 'all', show to all students
          if (liveClass.mode == 'all') {
            print('✅ Class ${liveClass.topic} is open to all students');
            return true;
          }

          print(
            '❌ Class ${liveClass.topic} not available for student $studentId',
          );
          return false;
        }).toList();

        print(
          '🎯 Filtered ${filteredClasses.length} classes for student $studentId',
        );

        return StudentLiveClassesResponse(
          success: true,
          liveClasses: filteredClasses,
        );
      } else if (response.statusCode == 404) {
        // Return empty response for 404 (no classes found)
        return StudentLiveClassesResponse(success: true, liveClasses: []);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception(
          'Server error (${response.statusCode}). Please try again later.',
        );
      }
    } catch (e) {
      print('❌ Student live classes fetch error: $e'); // Debug

      // Check if it's a network/timeout error vs auth error
      if (e.toString().contains('SocketException') ||
          e.toString().contains('TimeoutException') ||
          e.toString().contains('Connection refused')) {
        print('🌐 Network error detected - will retry...');
        throw Exception(
          'Network connection failed. Please check your internet and try again.',
        );
      } else if (e.toString().contains('401') ||
          e.toString().contains('Authentication')) {
        print('🔐 Authentication error detected');
        throw Exception('Please login again to continue.');
      }

      // Emergency fallback - return empty data instead of throwing
      print('⚠️ Returning emergency fallback data due to API error');
      return StudentLiveClassesResponse(success: false, liveClasses: []);
    }
  }

  // REMOVED: Redundant fallback method - now filtering is done inline
}
