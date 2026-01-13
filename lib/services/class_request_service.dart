// lib/services/class_request_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/class_request_model.dart';

class ClassRequestService {
  static const String baseUrl = 'https://tourpicker.sohail.codes/api';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  /// Submit a new class request
  Future<Map<String, dynamic>> submitClassRequest(ClassRequest request) async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/class-requests'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(request.toJson()),
      );

      print('📤 Class Request Response: ${response.statusCode}');
      print('📤 Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': 'Class request submitted successfully!',
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to submit request',
        };
      }
    } catch (e) {
      print('❌ Error submitting class request: $e');
      return {'success': false, 'message': 'Error: ${e.toString()}'};
    }
  }

  /// Get all class requests for the current student
  Future<List<ClassRequest>> getMyClassRequests() async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/class-requests/my'),
        headers: {'Authorization': 'Bearer $token'},
      );

      print('📥 My Requests Response: ${response.statusCode}');
      print('📥 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Handle both array response and object with data field
        List<dynamic> requestsList;
        if (data is List) {
          requestsList = data;
        } else if (data is Map && data.containsKey('data')) {
          requestsList = data['data'] is List ? data['data'] : [];
        } else if (data is Map && data.containsKey('requests')) {
          requestsList = data['requests'] is List ? data['requests'] : [];
        } else {
          requestsList = [];
        }

        return requestsList.map((json) => ClassRequest.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load class requests');
      }
    } catch (e) {
      print('❌ Error fetching class requests: $e');
      return [];
    }
  }
}
