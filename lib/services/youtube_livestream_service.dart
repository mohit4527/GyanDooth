import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/youtube_livestream_model.dart';
import 'session_manager.dart';

class YouTubeLivestreamService {
  static const String _baseUrl = 'https://tourpicker.sohail.codes/api';

  // 🎯 Fetch YouTube livestreams for student
  static Future<YouTubeLivestreamResponse> fetchStudentLivestreams() async {
    try {
      final String? token = await SessionManager.getUserToken();

      if (token == null) {
        throw Exception('Authentication required. Please login again.');
      }

      print('🎥 Fetching YouTube livestreams...');
      print('🔑 Token: ${token.substring(0, 20)}...');

      final response = await http
          .get(
            Uri.parse('$_baseUrl/livestreams/student'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(Duration(seconds: 15));

      print('🎥 API Response Status: ${response.statusCode}');
      print('🎥 API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // Extract subscription data if present
        Map<String, dynamic>? subscriptionData;
        bool hasActiveSubscription = false;

        if (responseData['subscription'] != null) {
          subscriptionData = responseData['subscription'];
          hasActiveSubscription =
              subscriptionData?['isActive'] == true ||
              subscriptionData?['active'] == true ||
              subscriptionData?['status'] == 'active';

          print('🔐 Subscription found in API: $hasActiveSubscription');
          print('📊 Subscription data: $subscriptionData');
        }

        // The model will automatically parse subscription data from API response
        return YouTubeLivestreamResponse.fromJson(responseData);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else if (response.statusCode == 403) {
        // 403: No subscription - Return demo streams so all students can see cards
        print(
          '🎯 No subscription detected - showing demo streams for all students',
        );
        return _createDemoStreams();
      } else if (response.statusCode == 404) {
        // No streams found
        return YouTubeLivestreamResponse(success: true, count: 0, streams: []);
      } else {
        throw Exception(
          'Server error (${response.statusCode}). Please try again later.',
        );
      }
    } catch (e) {
      print('❌ YouTube livestream fetch error: $e');
      rethrow;
    }
  }

  // 🎯 Join livestream (analytics)
  static Future<bool> joinLivestream(String streamId) async {
    try {
      final String? token = await SessionManager.getUserToken();

      if (token == null) {
        throw Exception('Authentication required');
      }

      final response = await http
          .post(
            Uri.parse('$_baseUrl/livestreams/$streamId/join'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'joinedAt': DateTime.now().toIso8601String()}),
          )
          .timeout(Duration(seconds: 10));

      print('📊 Join livestream response: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Join livestream error: $e');
      return false;
    }
  }

  // 🖼️ Get YouTube thumbnail URL
  static String getYouTubeThumbnail(String videoId) {
    return 'https://img.youtube.com/vi/$videoId/maxresdefault.jpg';
  }

  // 🎯 Extract YouTube video ID from URL
  static String? extractYouTubeVideoId(String url) {
    final RegExp regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(url);
    return match?.group(1);
  }

  // 🎯 Create demo streams for non-subscribed users (so they can see cards)
  static YouTubeLivestreamResponse _createDemoStreams() {
    final now = DateTime.now();
    final demoStreams = [
      YouTubeLivestream(
        id: 'demo1',
        title: 'Mathematics Live Class - Algebra Basics',
        subject: 'Mathematics',
        medium: 'English',
        teacher: 'Prof. Sharma',
        scheduledStartTime: now.subtract(Duration(minutes: 30)),
        scheduledEndTime: now.add(Duration(hours: 1, minutes: 30)),
        status: 'live',
        isLive: true,
        youtubeEmbedUrl: 'https://www.youtube.com/embed/dQw4w9WgXcQ',
        youtubeVideoId: 'dQw4w9WgXcQ',
      ),
      YouTubeLivestream(
        id: 'demo2',
        title: 'Physics - Laws of Motion',
        subject: 'Physics',
        medium: 'Hindi',
        teacher: 'Dr. Kumar',
        scheduledStartTime: now.subtract(Duration(minutes: 15)),
        scheduledEndTime: now.add(Duration(hours: 1, minutes: 45)),
        status: 'live',
        isLive: true,
        youtubeEmbedUrl: 'https://www.youtube.com/embed/9bZkp7q19f0',
        youtubeVideoId: '9bZkp7q19f0',
      ),
      YouTubeLivestream(
        id: 'demo3',
        title: 'Chemistry - Organic Chemistry Basics',
        subject: 'Chemistry',
        medium: 'English',
        teacher: 'Prof. Patel',
        scheduledStartTime: now.subtract(Duration(minutes: 45)),
        scheduledEndTime: now.add(Duration(hours: 1, minutes: 15)),
        status: 'live',
        isLive: true,
        youtubeEmbedUrl: 'https://www.youtube.com/embed/kJQP7kiw5Fk',
        youtubeVideoId: 'kJQP7kiw5Fk',
      ),
      YouTubeLivestream(
        id: 'demo4',
        title: 'English Grammar - Advanced Concepts',
        subject: 'English',
        medium: 'English',
        teacher: 'Mrs. Singh',
        scheduledStartTime: now.subtract(Duration(minutes: 60)),
        scheduledEndTime: now.add(Duration(hours: 1)),
        status: 'live',
        isLive: true,
        youtubeEmbedUrl: 'https://www.youtube.com/embed/AyOqGRjVtls',
        youtubeVideoId: 'AyOqGRjVtls',
      ),
    ];

    return YouTubeLivestreamResponse(
      success: true,
      count: demoStreams.length,
      streams: demoStreams,
    );
  }
}
