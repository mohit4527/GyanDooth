import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:gyan_dooth/services/session_manager.dart';

import 'dart:io';

class ApiResponse {
  final bool success;
  final String message;

  ApiResponse({required this.success, required this.message});
}

class TeacherClassDeleteService {
  static Future<ApiResponse> deleteClass(String classId) async {
    try {
      final token = await SessionManager.getUserToken();
      final url = Uri.parse(
        'http://tourpicker.sohail.codes/api/classeroom/teacher/$classId',
      );

      final response = await http
          .delete(
            url,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      switch (response.statusCode) {
        case 200:
        case 204:
          return ApiResponse(
            success: true,
            message: "Class deleted successfully",
          );
        case 400:
          return ApiResponse(success: false, message: "Bad Request");
        case 401:
          return ApiResponse(
            success: false,
            message: "Unauthorized. Please login again.",
          );
        case 403:
          return ApiResponse(
            success: false,
            message: "Forbidden. You don’t have permission.",
          );
        case 404:
          return ApiResponse(success: false, message: "Class not found.");
        case 500:
          return ApiResponse(
            success: false,
            message: "Server error. Try again later.",
          );
        default:
          return ApiResponse(
            success: false,
            message: "Unexpected error: ${response.statusCode}",
          );
      }
    } on SocketException {
      return ApiResponse(success: false, message: "No Internet connection");
    } on TimeoutException {
      return ApiResponse(success: false, message: "Request timed out");
    } catch (e) {
      return ApiResponse(success: false, message: "Error: $e");
    }
  }
}
