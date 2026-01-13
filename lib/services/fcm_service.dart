import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'session_manager.dart';

class FCMService {
  /// Send FCM token to backend after login
  static Future<void> sendTokenToBackend() async {
    try {
      // Get FCM token
      final fcmToken = await FirebaseMessaging.instance.getToken();

      if (fcmToken == null) {
        print('❌ FCM Token is null, cannot send to backend');
        return;
      }

      // Get user session info
      final userId = await SessionManager.getUserId();
      final userRole = await SessionManager.getUserRole();
      final token = await SessionManager.getUserToken();

      if (userId == null || userRole == null || token == null) {
        print('❌ User session invalid, cannot send FCM token');
        return;
      }

      print('📤 === SENDING FCM TOKEN TO BACKEND ===');
      print('👤 User ID: $userId');
      print('👤 Role: $userRole');
      print('🔑 FCM Token: $fcmToken');

      // Send to backend API
      final response = await http.post(
        Uri.parse('http://tourpicker.sohail.codes/api/users/fcm-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'fcm_token': fcmToken,
          'user_id': userId,
          'role': userRole,
          'device_id': fcmToken.substring(
            0,
            20,
          ), // Use part of token as device ID
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ FCM token sent to backend successfully');

        // Subscribe to role-specific topic
        await subscribeToRoleTopic(userRole);
      } else {
        print('❌ Failed to send FCM token: ${response.statusCode}');
        print('Response: ${response.body}');
      }
    } catch (e) {
      print('❌ Error sending FCM token to backend: $e');
    }
  }

  /// Subscribe to role-specific topic (teacher/student)
  static Future<void> subscribeToRoleTopic(String role) async {
    try {
      // Subscribe to "all_users" topic
      await FirebaseMessaging.instance.subscribeToTopic('all_users');
      print('✅ Subscribed to topic: all_users');

      // Subscribe to role-specific topic
      if (role == 'teacher') {
        await FirebaseMessaging.instance.subscribeToTopic('teachers');
        print('✅ Subscribed to topic: teachers');
      } else if (role == 'student') {
        await FirebaseMessaging.instance.subscribeToTopic('students');
        print('✅ Subscribed to topic: students');
      } else if (role == 'parent') {
        await FirebaseMessaging.instance.subscribeToTopic('parents');
        print('✅ Subscribed to topic: parents');
      }

      print('🎯 User will receive notifications for: $role');
    } catch (e) {
      print('❌ Error subscribing to topic: $e');
    }
  }

  /// Unsubscribe from all topics on logout
  static Future<void> unsubscribeFromAllTopics() async {
    try {
      final userRole = await SessionManager.getUserRole();

      // Unsubscribe from all topics
      await FirebaseMessaging.instance.unsubscribeFromTopic('all_users');
      print('✅ Unsubscribed from topic: all_users');

      if (userRole == 'teacher') {
        await FirebaseMessaging.instance.unsubscribeFromTopic('teachers');
        print('✅ Unsubscribed from topic: teachers');
      } else if (userRole == 'student') {
        await FirebaseMessaging.instance.unsubscribeFromTopic('students');
        print('✅ Unsubscribed from topic: students');
      } else if (userRole == 'parent') {
        await FirebaseMessaging.instance.unsubscribeFromTopic('parents');
        print('✅ Unsubscribed from topic: parents');
      }

      print('🔕 Unsubscribed from all notification topics');
    } catch (e) {
      print('❌ Error unsubscribing from topics: $e');
    }
  }

  /// Delete FCM token from backend on logout
  static Future<void> deleteTokenFromBackend() async {
    try {
      final token = await SessionManager.getUserToken();

      if (token == null) {
        print('⚠️ No auth token, skipping FCM token deletion');
        return;
      }

      final response = await http.delete(
        Uri.parse('http://tourpicker.sohail.codes/api/users/fcm-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        print('✅ FCM token deleted from backend');
      } else {
        print('⚠️ Could not delete FCM token: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error deleting FCM token: $e');
    }
  }
}
