import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/teacher_model.dart';

class PublicTeachersApiService {
  static const String _baseUrl = 'https://tourpicker.sohail.codes/api';

  /// Fetch all public teachers (offline/home tuition teachers)
  static Future<TeachersResponse> fetchPublicTeachers() async {
    try {
      print('📡 Fetching public teachers...');

      final response = await http.get(
        Uri.parse('$_baseUrl/teachers/public'),
        headers: {'Content-Type': 'application/json'},
      );

      print('📥 Public Teachers Response Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('✅ Public teachers data received');
        print('📊 Response structure: ${responseData.keys}');
        print('🔍 Full response: $responseData');

        return TeachersResponse.fromJson(responseData);
      } else {
        print('❌ Failed to fetch public teachers: ${response.statusCode}');
        print('Response: ${response.body}');
        throw Exception(
          'Failed to load public teachers: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('💥 Error in fetchPublicTeachers: $e');
      throw Exception('Error fetching public teachers: $e');
    }
  }
}
