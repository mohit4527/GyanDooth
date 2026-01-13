import 'package:gyan_dooth/services/LocalStoreage.dart';
import 'package:gyan_dooth/const/AppConst.dart';

class SessionManager {
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _userRoleKey = 'user_role';
  static const String _userTokenKey = 'user_token';
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name';
  static const String _userPhoneKey = 'user_phone';
  static const String _loginTimeKey = 'login_time';
  static const String _inVideoSessionKey = 'in_video_session';

  // Save login session
  static Future<void> saveLoginSession({
    required String role,
    required String token,
    required String userId,
    required String userName,
    required String phone,
  }) async {
    final prefs = SharedPrefsHelper();

    // 💾 === SAVING LOGIN SESSION ===
    print('💾 === SAVING LOGIN SESSION TO LOCAL STORAGE ===');
    print('👤 Role: ${role.toUpperCase()}');
    print('👤 User: $userName');
    print('🆔 User ID: $userId');
    print('📱 Phone: $phone');
    print('🔑 === SAVING LOGIN TOKEN ===');
    print('🔐 TOKEN: $token');
    print('🔑 TOKEN LENGTH: ${token.length} characters');
    print('💾 === END SAVING SESSION ===');

    await prefs.setBool(_isLoggedInKey, true);
    await prefs.setString(_userRoleKey, role);
    await prefs.setString(_userTokenKey, token);
    await prefs.setString(_userIdKey, userId);
    await prefs.setString(_userNameKey, userName);
    await prefs.setString(_userPhoneKey, phone);
    await prefs.setString(_loginTimeKey, DateTime.now().toIso8601String());

    // Also save in existing keys for compatibility
    await prefs.setString(AppConst.token, token);
    await prefs.setString(AppConst.userId, userId);
    await prefs.setBool(AppConst.isTeacherLogin, role == 'teacher');
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final prefs = SharedPrefsHelper();
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  // Get user role
  static Future<String?> getUserRole() async {
    final prefs = SharedPrefsHelper();
    return prefs.getString(_userRoleKey);
  }

  // Get user token
  static Future<String?> getUserToken() async {
    final prefs = SharedPrefsHelper();
    final token = prefs.getString(_userTokenKey);

    // 🔍 === RETRIEVING LOGIN TOKEN ===
    print('🔍 === RETRIEVING STORED LOGIN TOKEN ===');
    if (token != null && token.isNotEmpty) {
      print('✅ Token found in storage');
      print('🔑 TOKEN LENGTH: ${token.length} characters');
      print('🔐 FULL TOKEN: $token');
    } else {
      print('❌ No token found in storage');
    }
    print('🔍 === END TOKEN RETRIEVAL ===');

    return token;
  }

  // Get user ID
  static Future<String?> getUserId() async {
    final prefs = SharedPrefsHelper();
    return prefs.getString(_userIdKey);
  }

  // Get user name
  static Future<String?> getUserName() async {
    final prefs = SharedPrefsHelper();
    return prefs.getString(_userNameKey);
  }

  // Get user phone
  static Future<String?> getUserPhone() async {
    final prefs = SharedPrefsHelper();
    return prefs.getString(_userPhoneKey);
  }

  // Get login time
  static Future<DateTime?> getLoginTime() async {
    final prefs = SharedPrefsHelper();
    final timeString = prefs.getString(_loginTimeKey);
    if (timeString != null) {
      return DateTime.parse(timeString);
    }
    return null;
  }

  // Check if session is valid (within 30 days)
  static Future<bool> isSessionValid() async {
    final isLoggedIn = await SessionManager.isLoggedIn();
    if (!isLoggedIn) return false;

    final loginTime = await getLoginTime();
    if (loginTime == null) return false;

    final now = DateTime.now();
    final difference = now.difference(loginTime);

    // Session expires after 30 days
    return difference.inDays < 30;
  }

  // Get user session data
  static Future<Map<String, dynamic>?> getUserSession() async {
    if (!await isSessionValid()) return null;

    return {
      'role': await getUserRole(),
      'token': await getUserToken(),
      'userId': await getUserId(),
      'userName': await getUserName(),
      'phone': await getUserPhone(),
      'loginTime': await getLoginTime(),
    };
  }

  // Clear session (logout)
  static Future<void> clearSession() async {
    final prefs = SharedPrefsHelper();

    await prefs.remove(_isLoggedInKey);
    await prefs.remove(_userRoleKey);
    await prefs.remove(_userTokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userPhoneKey);
    await prefs.remove(_loginTimeKey);

    // Also clear existing keys for compatibility
    await prefs.remove(AppConst.token);
    await prefs.remove(AppConst.userId);
    await prefs.remove(AppConst.isTeacherLogin);
  }

  // Update session token (for token refresh)
  static Future<void> updateToken(String newToken) async {
    final prefs = SharedPrefsHelper();
    await prefs.setString(_userTokenKey, newToken);
    await prefs.setString(AppConst.token, newToken);
  }

  // Video session management
  static Future<void> setVideoSessionActive(bool isActive) async {
    final prefs = SharedPrefsHelper();
    await prefs.setBool(_inVideoSessionKey, isActive);
    print('🎥 Video session active: $isActive');
  }

  static Future<bool> isInVideoSession() async {
    final prefs = SharedPrefsHelper();
    return prefs.getBool(_inVideoSessionKey) ?? false;
  }

  // Force keep alive management
  static bool _forceKeepAlive = false;

  static void setForceKeepAlive(bool keepAlive) {
    _forceKeepAlive = keepAlive;
    print('🔒 Force keep alive: $keepAlive');
  }

  static bool getForceKeepAlive() {
    return _forceKeepAlive;
  }
}
