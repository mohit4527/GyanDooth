import 'dart:io';
import 'package:flutter/services.dart';

class ScreenProtectionService {
  static const platform = MethodChannel('com.gyaandoot.app/screenshot');

  /// Enable screenshot and screen recording protection
  static Future<void> enableProtection() async {
    try {
      if (Platform.isAndroid) {
        // For Android - call native method
        await platform.invokeMethod('enableProtection');
      } else if (Platform.isIOS) {
        // For iOS - call native method
        await platform.invokeMethod('protectScreen');
      }
    } catch (e) {
      print('Error enabling screen protection: $e');
    }
  }

  /// Disable screenshot and screen recording protection
  static Future<void> disableProtection() async {
    try {
      if (Platform.isAndroid) {
        // For Android - call native method
        await platform.invokeMethod('disableProtection');
      } else if (Platform.isIOS) {
        // For iOS - call native method
        await platform.invokeMethod('unprotectScreen');
      }
    } catch (e) {
      print('Error disabling screen protection: $e');
    }
  }
}
