import 'package:firebase_messaging/firebase_messaging.dart';
import 'notification_service.dart';

// Background message handler - must be top-level function
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('🌙 Background message received');
  print('📨 Message ID: ${message.messageId}');
  print('📝 Title: ${message.notification?.title}');
  print('📝 Body: ${message.notification?.body}');
  print('📦 Data: ${message.data}');
}

class FCMHandler {
  // Setup all FCM listeners
  static void setupListeners() {
    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('🔥 Foreground message received');
      print('📨 Message ID: ${message.messageId}');
      print('📝 Title: ${message.notification?.title}');
      print('📝 Body: ${message.notification?.body}');
      print('📦 Data: ${message.data}');

      // Show notification when app is in foreground
      NotificationService.showNotification(message);
    });

    // Notification opened when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('📲 Notification opened from background');
      print('📝 Title: ${message.notification?.title}');
      print('📦 Data: ${message.data}');
      // Handle navigation or action based on message data
      _handleNotificationTap(message);
    });

    // Check if app was opened from terminated state
    _checkInitialMessage();
  }

  // Check if app was opened from a notification when app was terminated
  static Future<void> _checkInitialMessage() async {
    RemoteMessage? initialMessage = await FirebaseMessaging.instance
        .getInitialMessage();

    if (initialMessage != null) {
      print('📲 App opened from terminated state via notification');
      print('📝 Title: ${initialMessage.notification?.title}');
      print('📦 Data: ${initialMessage.data}');
      _handleNotificationTap(initialMessage);
    }
  }

  // Handle notification tap action
  static void _handleNotificationTap(RemoteMessage message) {
    print('👆 Notification tapped: ${message.data}');

    // TODO: Add your navigation logic here
    // Example: Navigate to specific screen based on message.data
    /*
    if (message.data['type'] == 'chat') {
      // Navigate to chat screen
    } else if (message.data['type'] == 'material') {
      // Navigate to material screen
    }
    */
  }

  // Subscribe to topic
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      print('✅ Subscribed to topic: $topic');
    } catch (e) {
      print('❌ Error subscribing to topic: $e');
    }
  }

  // Unsubscribe from topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      print('❌ Unsubscribed from topic: $topic');
    } catch (e) {
      print('❌ Error unsubscribing from topic: $e');
    }
  }
}
