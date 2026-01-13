import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:gyan_dooth/SuperBoard/services/screen_protection_service.dart';
import 'package:gyan_dooth/services/LocalStoreage.dart';
import 'package:gyan_dooth/services/notification_service.dart';
import 'package:gyan_dooth/services/fcm_handler.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();
  print('✅ Firebase initialized');

  // Setup background message handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  print('✅ Background message handler registered');

  // Initialize Local Notifications
  await NotificationService.initialize();
  print('✅ Local notifications initialized');

  // Request notification permissions
  await NotificationService.requestPermissions();
  print('✅ Notification permissions requested');

  // Get and print FCM token
  await NotificationService.getToken();

  // Listen to token refresh
  NotificationService.listenToTokenRefresh();

  // Setup FCM listeners
  FCMHandler.setupListeners();
  print('✅ FCM listeners setup complete');

  await SharedPrefsHelper().init(); // initialize singleton
  await ScreenProtectionService.enableProtection();

  runApp(const ProviderScope(child: GyanDoothApp()));
}

class GyanDoothApp extends StatefulWidget {
  const GyanDoothApp({super.key});

  @override
  State<GyanDoothApp> createState() => _GyanDoothAppState();
}

class _GyanDoothAppState extends State<GyanDoothApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ensure protection is enabled
    ScreenProtectionService.enableProtection();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-enable protection when app comes to foreground
      ScreenProtectionService.enableProtection();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Set status bar style
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'GYANDOOT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
