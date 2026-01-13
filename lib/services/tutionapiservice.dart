// lib/services/tutionapiservice.dart

import 'dart:convert';
import 'package:gyan_dooth/models/tution_model.dart';
import 'package:http/http.dart' as http;
import 'package:gyan_dooth/const/AppConst.dart';
import 'package:gyan_dooth/services/session_manager.dart';

class TuitionApiService {
  /// Fetch all tuitions (distance filtering done in provider)
  static Future<TuitionResponse> fetchTuitions() async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null || token.isEmpty) {
        throw Exception('No authentication token found');
      }

      print('🔍 Fetching all tuitions...');
      print('Token: ${token.substring(0, 20)}...');

      final uri = Uri.parse('${AppConst.apiBaseUrl}/tuition');
      print('🌐 API URL: $uri');

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📥 Tuition API Response:');
      print('Status Code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final tuitionResponse = TuitionResponse.fromJson(data);
        print('✅ Found ${tuitionResponse.count} tuitions from API');
        return tuitionResponse;
      } else {
        print('❌ Error Response: ${response.body}');
        throw Exception('Failed to load tuitions: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching tuitions: $e');
      throw Exception('Error fetching tuitions: $e');
    }
  }

  /// Fetch tuitions with filters
  static Future<TuitionResponse> fetchTuitionsWithFilters({
    String? mode,
    String? subject,
    String? className,
    String? board,
  }) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null || token.isEmpty) {
        throw Exception('No authentication token found');
      }

      // Build query parameters
      final queryParams = <String, String>{};
      if (mode != null) queryParams['mode'] = mode;
      if (subject != null) queryParams['subject'] = subject;
      if (className != null) queryParams['class'] = className;
      if (board != null) queryParams['board'] = board;

      final uri = Uri.parse('${AppConst.apiBaseUrl}/tuition')
          .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

      print('🔍 Fetching tuitions with filters: $queryParams');

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📥 Response Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final tuitionResponse = TuitionResponse.fromJson(data);
        print('✅ Filtered tuitions: ${tuitionResponse.count} items');
        return tuitionResponse;
      } else {
        throw Exception('Failed to load tuitions: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching tuitions: $e');
      throw Exception('Error fetching tuitions: $e');
    }
  }
}