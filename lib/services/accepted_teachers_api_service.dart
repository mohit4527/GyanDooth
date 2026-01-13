import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/AcceptedTeacherModel.dart';

class AcceptedTeachersApiService {
  static const String baseUrl = "http://tourpicker.sohail.codes/api";

  static Future<AcceptedTeachersResponse> fetchAcceptedTeachers(
    String token,
  ) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/students/my/teachers"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return AcceptedTeachersResponse.fromJson(jsonData);
      } else {
        throw Exception(
          "Failed to fetch accepted teachers: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Network error: ${e.toString()}");
    }
  }
}
