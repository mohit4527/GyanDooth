import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/live_youtube_class_model.dart';
import 'session_manager.dart';

class LiveYouTubeClassService {
  static const String _baseUrl = 'http://tourpicker.sohail.codes/api';

  // 🎯 Fetch all live YouTube classes
  static Future<LiveYouTubeClassResponse> fetchLiveClasses({
    String? subject,
    bool onlyActive = false,
  }) async {
    try {
      final String? token = await SessionManager.getUserToken();
      final String? studentId = await SessionManager.getUserId();

      if (token == null || studentId == null) {
        throw Exception('Authentication required. Please login again.');
      }

      String endpoint = '$_baseUrl/live-youtube-classes';

      // Add query parameters
      List<String> queryParams = [];
      if (subject != null && subject.isNotEmpty) {
        queryParams.add('subject=${Uri.encodeComponent(subject)}');
      }
      if (onlyActive) {
        queryParams.add('active_only=true');
      }

      if (queryParams.isNotEmpty) {
        endpoint += '?${queryParams.join('&')}';
      }

      print('🎥 Fetching live YouTube classes from: $endpoint');

      final response = await http
          .get(
            Uri.parse(endpoint),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(Duration(seconds: 15));

      print('🎥 Live classes API response: ${response.statusCode}');
      print('🎥 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return LiveYouTubeClassResponse.fromJson(responseData);
      } else if (response.statusCode == 404) {
        // No classes found
        return LiveYouTubeClassResponse(
          success: true,
          liveClasses: [],
          message: 'No live classes found',
        );
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception(
          'Server error (${response.statusCode}). Please try again later.',
        );
      }
    } catch (e) {
      print('❌ Live YouTube classes fetch error: $e');

      // Return empty response with error message
      return LiveYouTubeClassResponse(
        success: false,
        liveClasses: [],
        message: 'Failed to load live classes: $e',
      );
    }
  }

  // 🔐 Check student subscription status
  static Future<StudentSubscription?> checkStudentSubscription() async {
    try {
      final String? token = await SessionManager.getUserToken();
      final String? studentId = await SessionManager.getUserId();

      if (token == null || studentId == null) {
        throw Exception('Authentication required');
      }

      final response = await http
          .get(
            Uri.parse('$_baseUrl/student-subscription/$studentId'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(Duration(seconds: 10));

      print('🔐 Subscription check response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true &&
            responseData['subscription'] != null) {
          return StudentSubscription.fromJson(responseData['subscription']);
        }
      } else if (response.statusCode == 404) {
        // No subscription found - return free tier
        return StudentSubscription(
          id: 'free_tier',
          studentId: studentId,
          subscriptionType: 'free',
          startDate: DateTime.now(),
          endDate: DateTime.now().add(Duration(days: 365)),
          isActive: true,
          allowedSubjects: ['Math', 'Science'], // Free tier subjects
          features: {'max_classes_per_month': 5},
        );
      }

      return null;
    } catch (e) {
      print('❌ Subscription check error: $e');
      return null;
    }
  }

  // 📊 Join live class (increment viewer count)
  static Future<bool> joinLiveClass(String classId) async {
    try {
      final String? token = await SessionManager.getUserToken();
      final String? studentId = await SessionManager.getUserId();

      if (token == null || studentId == null) return false;

      final response = await http
          .post(
            Uri.parse('$_baseUrl/live-youtube-classes/$classId/join'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'student_id': studentId,
              'joined_at': DateTime.now().toIso8601String(),
            }),
          )
          .timeout(Duration(seconds: 10));

      print('📊 Join class response: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Join class error: $e');
      return false;
    }
  }

  // 🎯 Get YouTube video ID from URL
  static String? extractYouTubeVideoId(String url) {
    final RegExp regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(url);
    return match?.group(1);
  }

  // 🖼️ Get YouTube thumbnail URL
  static String getYouTubeThumbnail(
    String videoId, {
    String quality = 'maxresdefault',
  }) {
    return 'https://img.youtube.com/vi/$videoId/$quality.jpg';
  }
}
