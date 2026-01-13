// lib/services/forgot_password_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;

class ForgotPasswordService {
  static const String baseUrl = 'https://tourpicker.sohail.codes/api';

  /// Step 1: Request OTP
  static Future<Map<String, dynamic>> requestOTP(String phone) async {
    try {
      print('📤 Requesting OTP for phone: $phone');

      final response = await http.post(
        Uri.parse('$baseUrl/auth/forgot-password/request-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone}),
      );

      print('📥 OTP Request Response: ${response.statusCode}');
      print('📥 Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'OTP sent successfully!',
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to send OTP',
        };
      }
    } catch (e) {
      print('❌ Error requesting OTP: $e');
      return {'success': false, 'message': 'Network error: ${e.toString()}'};
    }
  }

  /// Step 2: Verify OTP
  static Future<Map<String, dynamic>> verifyOTP(
    String phone,
    String otp,
  ) async {
    try {
      print('📤 Verifying OTP for phone: $phone, OTP: $otp');

      final response = await http.post(
        Uri.parse('$baseUrl/auth/forgot-password/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone, 'otp': otp}),
      );

      print('📥 OTP Verify Response: ${response.statusCode}');
      print('📥 Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'OTP verified successfully!',
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'message': error['message'] ?? 'Invalid OTP'};
      }
    } catch (e) {
      print('❌ Error verifying OTP: $e');
      return {'success': false, 'message': 'Network error: ${e.toString()}'};
    }
  }

  /// Step 3: Reset Password
  static Future<Map<String, dynamic>> resetPassword(
    String phone,
    String newPassword,
  ) async {
    try {
      print('📤 Resetting password for phone: $phone');

      final response = await http.post(
        Uri.parse('$baseUrl/auth/forgot-password/reset'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone, 'newPassword': newPassword}),
      );

      print('📥 Reset Password Response: ${response.statusCode}');
      print('📥 Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Password reset successfully!',
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to reset password',
        };
      }
    } catch (e) {
      print('❌ Error resetting password: $e');
      return {'success': false, 'message': 'Network error: ${e.toString()}'};
    }
  }
}
