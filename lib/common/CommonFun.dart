// Logout handler function
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../screens/login_screen.dart';
import '../services/session_manager.dart';
import '../theme/app_theme.dart';

Future<void> handleLogout(BuildContext context) async {
  // Show confirmation dialog
  final bool? shouldLogout = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Logout'),
      content: const Text('Are you sure you want to logout?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          child: const Text('Logout'),
        ),
      ],
    ),
  );

  if (shouldLogout == true) {
    try {
      // 🔔 Unsubscribe from FCM topics
      try {
        final userRole = await SessionManager.getUserRole();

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
        print('⚠️ Could not unsubscribe from topics: $e');
        // Continue with logout even if unsubscribe fails
      }

      // Clear session data
      await SessionManager.clearSession();

      // Show logout message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Logged out successfully'),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      // Navigate to login screen
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      // Handle logout error
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

// Function to get current address using geolocator and geocoding packages
Future<String?> getCurrentAddress() async {
  bool serviceEnabled;
  LocationPermission permission;

  // Check if location service is enabled
  serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    return "Location services are disabled.";
  }

  // Check permissions
  permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      return "Location permission denied.";
    }
  }

  if (permission == LocationPermission.deniedForever) {
    return "Location permission permanently denied.";
  }

  // Get current position
  Position position = await Geolocator.getCurrentPosition(
    desiredAccuracy: LocationAccuracy.high,
  );

  // Convert to placemarks (address)
  List<Placemark> placemarks = await placemarkFromCoordinates(
    position.latitude,
    position.longitude,
  );

  if (placemarks.isNotEmpty) {
    Placemark place = placemarks.first;
    return "${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}";
  } else {
    return "No address available.";
  }
}
