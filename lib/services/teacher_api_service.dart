import 'dart:convert';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:http/http.dart' as http;
import 'package:gyan_dooth/const/AppConst.dart';
import 'package:gyan_dooth/models/teacher_model.dart';

class TeacherApiService {
  // Fetch teachers by mode (Online/Offline)
  static Future<TeachersResponse> fetchTeachersByMode(String mode) async {
    try {
      // Get the student token from shared preferences
      final token = await SessionManager.getUserToken() ?? '';
      print("user token ----------- $token");
      final response = await http.get(
        Uri.parse('${AppConst.apiBaseUrl}/students/teachers?mode=$mode'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return TeachersResponse.fromJson(data);
      } else {
        throw Exception(
          "Failed to load teachers. Status: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Error fetching teachers: ${e.toString()}");
    }
  }

  // Fetch all teachers and filter locally
  static Future<Map<String, List<Teacher>>> fetchAllTeachers() async {
    try {
      // Get the student token from shared preferences
      final token = await SessionManager.getUserToken() ?? '';

      final response = await http.get(
        Uri.parse('${AppConst.apiBaseUrl}/students/teachers'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final teachersResponse = TeachersResponse.fromJson(data);

        // Filter teachers by mode
        final onlineTeachers = teachersResponse.teachers
            .where((teacher) => teacher.isOnline)
            .toList();

        final offlineTeachers = teachersResponse.teachers
            .where((teacher) => teacher.isOffline)
            .toList();

        return {'online': onlineTeachers, 'offline': offlineTeachers};
      } else {
        throw Exception(
          "Failed to load teachers. Status: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Error fetching teachers: ${e.toString()}");
    }
  }

  // Fetch nearby offline teachers within 10km radius
  static Future<TeachersResponse> fetchNearbyOfflineTeachers() async {
    try {
      // Get the student token from shared preferences
      final token = await SessionManager.getUserToken() ?? '';
      print("🔍 Fetching nearby offline teachers within 10km radius");

      final response = await http.get(
        Uri.parse(
          '${AppConst.apiBaseUrl}/students/teachers?mode=Offline&radius=10',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("📍 Found ${data['count'] ?? 0} nearby offline teachers");
        return TeachersResponse.fromJson(data);
      } else {
        throw Exception(
          "Failed to load nearby teachers. Status: ${response.statusCode}",
        );
      }
    } catch (e) {
      print("❌ Error fetching nearby offline teachers: ${e.toString()}");
      throw Exception("Error fetching nearby teachers: ${e.toString()}");
    }
  }

  // Fetch teachers with location-based filtering
  static Future<Map<String, List<Teacher>>>
  fetchAllTeachersWithLocation() async {
    try {
      // Get the student token from shared preferences
      final token = await SessionManager.getUserToken() ?? '';

      // Fetch online teachers (no location restriction)
      final onlineResponse = await http.get(
        Uri.parse('${AppConst.apiBaseUrl}/students/teachers?mode=Online'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      // Fetch nearby offline teachers (within 10km)
      final offlineResponse = await http.get(
        Uri.parse(
          '${AppConst.apiBaseUrl}/students/teachers?mode=Offline&radius=10',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      List<Teacher> onlineTeachers = [];
      List<Teacher> offlineTeachers = [];

      if (onlineResponse.statusCode == 200) {
        final onlineData = json.decode(onlineResponse.body);
        final onlineTeachersResponse = TeachersResponse.fromJson(onlineData);
        onlineTeachers = onlineTeachersResponse.teachers;
        print("✅ Found ${onlineTeachers.length} online teachers");
      }

      if (offlineResponse.statusCode == 200) {
        final offlineData = json.decode(offlineResponse.body);
        final offlineTeachersResponse = TeachersResponse.fromJson(offlineData);
        offlineTeachers = offlineTeachersResponse.teachers;
        print("📍 Found ${offlineTeachers.length} nearby offline teachers");
      }

      return {'online': onlineTeachers, 'offline': offlineTeachers};
    } catch (e) {
      print("❌ Error fetching teachers with location: ${e.toString()}");
      throw Exception("Error fetching teachers: ${e.toString()}");
    }
  }
}
