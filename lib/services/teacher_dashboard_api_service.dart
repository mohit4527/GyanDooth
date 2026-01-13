import 'dart:convert';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:http/http.dart' as http;
import '../models/teacher_dashboard_model.dart';

class TeacherDashboardApiService {
  static const String _url =
      'http://tourpicker.sohail.codes/api/teachers/dashboard';

  static Future<TeacherDashboard> fetchDashboard() async {
    String? token = await SessionManager.getUserToken();
    final response = await http.get(
      Uri.parse(_url),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    if (response.statusCode == 200) {
      return TeacherDashboard.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch teacher dashboard: ${response.body}');
    }
  }
}
