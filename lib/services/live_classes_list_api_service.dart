import 'dart:convert';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:http/http.dart' as http;
import '../models/live_classes_list_model.dart';

class LiveClassesListApiService {
  static const String _baseUrl =
      'http://tourpicker.sohail.codes/live-classes/teacher';

  static Future<LiveClassesResponse> fetchLiveClasses() async {
    try {
      final String? teacherId = await SessionManager.getUserId();
      final String? token = await SessionManager.getUserToken();

      if (teacherId == null || teacherId.isEmpty) {
        throw Exception('Teacher ID not found. Please login again.');
      }

      print('Fetching live classes for teacher: $teacherId'); // Debug

      final response = await http.get(
        Uri.parse('$_baseUrl/$teacherId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('Live classes API response: ${response.statusCode}'); // Debug
      print('Response body: ${response.body}'); // Debug

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return LiveClassesResponse.fromJson(responseData);
      } else if (response.statusCode == 404) {
        // Return empty response for 404 (no classes found)
        return LiveClassesResponse(success: true, liveClasses: []);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else {
        throw Exception(
          'Server error (${response.statusCode}). Please try again later.',
        );
      }
    } catch (e) {
      print('Live classes fetch error: $e'); // Debug

      // Emergency fallback - return empty data instead of throwing
      print('Returning emergency fallback data due to API error');
      return LiveClassesResponse(success: false, liveClasses: []);
    }
  }
}
