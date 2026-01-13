// Quick test file to debug Student Live Classes API issue
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'services/session_manager.dart';

void main() async {
  print('🧪 === TESTING STUDENT LIVE CLASSES API ===');

  try {
    // Check session data
    final token = await SessionManager.getUserToken();
    final studentId = await SessionManager.getUserId();
    final userRole = await SessionManager.getUserRole();

    print('📋 Session Info:');
    print('   Token exists: ${token != null && token.isNotEmpty}');
    print('   Student ID: $studentId');
    print('   User Role: $userRole');

    if (token == null) {
      print('❌ No token found - user needs to login first');
      return;
    }

    // Test API call
    final apiUrl = 'http://tourpicker.sohail.codes/live-classes';
    print('\n🌐 Making API call to: $apiUrl');

    final response = await http
        .get(
          Uri.parse('$apiUrl?t=${DateTime.now().millisecondsSinceEpoch}'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
            'Cache-Control': 'no-cache',
          },
        )
        .timeout(const Duration(seconds: 15));

    print('📡 Response Status: ${response.statusCode}');
    print('📄 Response Length: ${response.body.length}');

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      print('\n✅ API Response Success!');

      // Check response structure
      if (responseData['liveClasses'] != null) {
        final classes = responseData['liveClasses'] as List;
        print('📚 Total Classes Found: ${classes.length}');

        // Print each class for debugging
        for (int i = 0; i < classes.length && i < 3; i++) {
          final liveClass = classes[i];
          print('\n📝 Class ${i + 1}:');
          print('   Topic: ${liveClass['topic'] ?? 'N/A'}');
          print('   Mode: ${liveClass['mode'] ?? 'N/A'}');
          print('   ClassLevel: ${liveClass['classLevel'] ?? 'N/A'}');
          print(
            '   AssignedStudents: ${liveClass['assignedStudents']?.length ?? 0}',
          );

          // Check if student is assigned
          if (liveClass['assignedStudents'] != null && studentId != null) {
            final assignedStudents = liveClass['assignedStudents'] as List;
            bool isAssigned = assignedStudents.any(
              (student) =>
                  student['studentId'] == studentId ||
                  student['id'] == studentId,
            );
            print('   Student Assigned: $isAssigned');
          }

          // Check mode
          if (liveClass['mode'] == 'all') {
            print('   ✅ Open to all students');
          }
        }

        // Filter logic test
        print('\n🔍 Filtering for Student: $studentId');
        int matchedClasses = 0;

        for (final liveClass in classes) {
          bool shouldShow = false;

          // Check assigned students
          if (liveClass['assignedStudents'] != null && studentId != null) {
            final assignedStudents = liveClass['assignedStudents'] as List;
            bool isAssigned = assignedStudents.any(
              (student) =>
                  student['studentId'] == studentId ||
                  student['id'] == studentId,
            );
            if (isAssigned) shouldShow = true;
          }

          // Check if mode is 'all'
          if (liveClass['mode'] == 'all') {
            shouldShow = true;
          }

          if (shouldShow) {
            matchedClasses++;
            print('   ✅ ${liveClass['topic']} - Available');
          }
        }

        print(
          '\n🎯 Result: $matchedClasses/${classes.length} classes available for student',
        );
      } else {
        print('❌ No liveClasses field in response');
        print('Response keys: ${responseData.keys.toList()}');
      }
    } else {
      print('❌ API Error: ${response.statusCode}');
      print('Body: ${response.body}');
    }
  } catch (e) {
    print('❌ Exception: $e');
  }
}
