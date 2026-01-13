import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AgoraTokenHelper {
  // Stable UID management with SharedPreferences
  static const String _uidKey = 'agora_stable_uid';
  static const String _userRoleKey = 'agora_user_role';

  /// Generate UID based on actual user ID from API (dynamic)
  static Future<int> getStableUid({
    required String userRole, 
    String? userId
  }) async {
    final prefs = await SharedPreferences.getInstance();

    // If userId provided, convert to integer UID
    if (userId != null && userId.isNotEmpty) {
      final dynamicUid = _convertUserIdToUid(userId);
      print('🆔 DYNAMIC UID: $dynamicUid from API User ID: $userId');
      
      // Store for consistency
      await prefs.setInt('${_uidKey}_$userId', dynamicUid);
      await prefs.setString(_userRoleKey, userRole);
      
      return dynamicUid;
    }

    // Check if we have a stored UID
    final storedUid = prefs.getInt('${_uidKey}_$userRole');
    if (storedUid != null) {
      print('📱 Retrieved stored UID: $storedUid for role: $userRole');
      return storedUid;
    }

    // Fallback: generate random UID for testing
    final newUid = Random().nextInt(900000) + 100000; // 6-digit number
    await prefs.setInt('${_uidKey}_$userRole', newUid);
    await prefs.setString(_userRoleKey, userRole);

    print('🆔 Generated fallback UID: $newUid for role: $userRole');
    return newUid;
  }

  /// Convert API User ID string to integer UID for Agora
  static int _convertUserIdToUid(String userId) {
    // Convert string ID to consistent integer
    final bytes = utf8.encode(userId);
    var hash = 0;
    for (var byte in bytes) {
      hash = ((hash << 5) - hash + byte) & 0x7FFFFFFF; // Keep positive
    }
    // Ensure UID is in valid range (1 to 2^32-1)
    return (hash % 900000) + 100000; // 6-digit positive number
  }

  /// Safely fetch RTC token with fallback
  static Future<String?> fetchRtcToken({
    required String appId,
    required String appCertificate,
    required String channelName,
    required int uid,
  }) async {
    try {
      // For testing purposes, return null token
      // Agora allows null tokens for testing with AppID only
      print(
        '🔐 Using null token for testing - channel: $channelName, UID: $uid',
      );
      return null;
    } catch (e) {
      print('⚠️ Token generation failed: $e - Using null token for testing');
      return null; // Return null for test mode
    }
  }

  // Agora token generation for channel access
  // Note: In production, generate tokens on your server for security
  static String generateRtcToken({
    required String appId,
    required String appCertificate,
    required String channelName,
    required String uid,
    int expireTimeInSeconds = 3600,
  }) {
    // Simplified token generation for demo purposes
    // In production, use proper Agora token generation service
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final privilegeExpireTime = now + expireTimeInSeconds;

    final message = {
      'appId': appId,
      'channelName': channelName,
      'uid': uid,
      'expire': privilegeExpireTime,
      'salt': Random().nextInt(99999999),
      'ts': now,
    };

    final messageStr = jsonEncode(message);
    final key = utf8.encode(appCertificate);
    final bytes = utf8.encode(messageStr);

    final hmacSha256 = Hmac(sha256, key);
    final signature = hmacSha256.convert(bytes);

    // Simple base64 encoding for demo (NOT production-ready)
    final token = base64Encode(
      utf8.encode('$messageStr.${signature.toString()}'),
    );
    return token;
  }

  static String generateRtmToken({
    required String appId,
    required String appCertificate,
    required String userId,
    int expireTimeInSeconds = 3600,
  }) {
    // RTM token for messaging
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final privilegeExpireTime = now + expireTimeInSeconds;

    final message = {
      'appId': appId,
      'userId': userId,
      'expire': privilegeExpireTime,
      'salt': Random().nextInt(99999999),
      'ts': now,
    };

    final messageStr = jsonEncode(message);
    final key = utf8.encode(appCertificate);
    final bytes = utf8.encode(messageStr);

    final hmacSha256 = Hmac(sha256, key);
    final signature = hmacSha256.convert(bytes);

    return base64Encode(utf8.encode('$messageStr.${signature.toString()}'));
  }

  // Generate simple UID for Agora (fallback method)
  static int generateUid() {
    return Random().nextInt(4294967295); // Max uint32 value
  }

  /// Clear stored UID (for testing/logout)
  static Future<void> clearStoredUid() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_uidKey);
    await prefs.remove(_userRoleKey);
    print('🗑️ Cleared stored UID data');
  }
}
