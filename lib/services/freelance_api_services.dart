// lib/services/freelance_classroom_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:gyan_dooth/services/session_manager.dart';

class FreelanceClassroomService {
  static const String baseUrl = 'https://tourpicker.sohail.codes/api';

  // 📚 Get all freelance classrooms
  static Future<Map<String, dynamic>> getAllClassrooms() async {
    try {
      print('📚 Fetching all freelance classrooms...');
      
      final response = await http.get(
        Uri.parse('$baseUrl/freelance-classroom/all'),
        headers: {'Content-Type': 'application/json'},
      );

      print('📡 Response Status: ${response.statusCode}');
      print('📡 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data;
      } else {
        throw Exception('Failed to load classrooms: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching classrooms: $e');
      throw Exception('Error loading classrooms: $e');
    }
  }

  // 💰 Purchase a classroom session (Create Razorpay order)
  static Future<Map<String, dynamic>> purchaseClassroom({
    required String sessionId,
    required String studentId,
  }) async {
    try {
      print('💰 Creating purchase order...');
      print('Session ID: $sessionId');
      print('Student ID: $studentId');
      
      final response = await http.post(
        Uri.parse('$baseUrl/freelance-classroom/purchase'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'sessionId': sessionId,
          'studentId': studentId,
        }),
      );

      print('📡 Purchase Response Status: ${response.statusCode}');
      print('📡 Purchase Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data;
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Purchase failed');
      }
    } catch (e) {
      print('❌ Error creating purchase: $e');
      throw Exception('Error creating purchase: $e');
    }
  }

  // ✅ Verify Razorpay payment
  static Future<Map<String, dynamic>> verifyPayment({
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
    required String sessionId,
    required String studentId,
  }) async {
    try {
      print('✅ Verifying payment...');
      
      final response = await http.post(
        Uri.parse('$baseUrl/freelance-classroom/verify-payment'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_order_id': razorpayOrderId,
          'razorpay_signature': razorpaySignature,
          'sessionId': sessionId,
          'studentId': studentId,
        }),
      );

      print('📡 Verification Response Status: ${response.statusCode}');
      print('📡 Verification Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data;
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Payment verification failed');
      }
    } catch (e) {
      print('❌ Error verifying payment: $e');
      throw Exception('Error verifying payment: $e');
    }
  }

  // 🎥 Join live classroom
 // In freelance_api_services.dart
static Future<Map<String, dynamic>> joinLiveClass({
  required String sessionId,
}) async {
  try {
    final token = await SessionManager.getUserToken();
    if (token == null || token.isEmpty) {
      throw Exception('User not logged in');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/freelance-classroom/join-live'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'token': token,
        'sessionId': sessionId,
      }),
    );

    print('📡 Join Live Response: ${response.statusCode}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      // Return the data directly as it comes from API
      return data;
    } else {
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Failed to join live class');
    }
  } catch (e) {
    throw Exception('Error joining live class: $e');
  }
}
  // 🔍 Get classroom details by ID
  static Future<Map<String, dynamic>> getClassroomById(String sessionId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/freelance-classroom/$sessionId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load classroom details');
      }
    } catch (e) {
      print('❌ Error fetching classroom: $e');
      throw Exception('Error loading classroom: $e');
    }
  }

  // 📊 Check if student has purchased a classroom
  static Future<bool> hasStudentPurchased({
    required String sessionId,
    required String studentId,
  }) async {
    try {
      final classroomData = await getClassroomById(sessionId);
      
      if (classroomData['classroom'] != null) {
        final purchasedStudents = classroomData['classroom']['purchasedStudents'] as List?;
        return purchasedStudents?.contains(studentId) ?? false;
      }
      
      return false;
    } catch (e) {
      print('❌ Error checking purchase status: $e');
      return false;
    }
  }
}