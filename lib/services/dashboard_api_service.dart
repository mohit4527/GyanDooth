import 'dart:convert';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:http/http.dart' as http;
import '../models/dashboard_model.dart';

class DashboardApiService {
  static const String _url =
      'http://tourpicker.sohail.codes/api/students/dashboard';

  static Future<StudentDashboard> fetchDashboard() async {
    final String? token = await SessionManager.getUserToken();
    final response = await http.get(
      Uri.parse(_url),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    if (response.statusCode == 200) {
      return StudentDashboard.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch dashboard: ${response.body}');
    }
  }
}
