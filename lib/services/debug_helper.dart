import 'package:http/http.dart' as http;
import 'session_manager.dart';

class DebugHelper {
  // Check session health
  static Future<Map<String, dynamic>> checkSession() async {
    try {
      final isLoggedIn = await SessionManager.isLoggedIn();
      final isSessionValid = await SessionManager.isSessionValid();
      final userRole = await SessionManager.getUserRole();
      final userId = await SessionManager.getUserId();
      final token = await SessionManager.getUserToken();
      final userName = await SessionManager.getUserName();

      return {
        'isLoggedIn': isLoggedIn,
        'isSessionValid': isSessionValid,
        'userRole': userRole,
        'userId': userId,
        'hasToken': token != null && token.isNotEmpty,
        'tokenLength': token?.length ?? 0,
        'userName': userName,
        'status': 'success',
      };
    } catch (e) {
      return {'status': 'error', 'error': e.toString()};
    }
  }

  // Check API connectivity
  static Future<Map<String, dynamic>> checkAPIConnectivity() async {
    try {
      final response = await http
          .get(
            Uri.parse('http://tourpicker.sohail.codes/api/health'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      return {
        'status': 'success',
        'responseCode': response.statusCode,
        'responseTime': 'Connected',
        'serverReachable': response.statusCode < 500,
      };
    } catch (e) {
      return {
        'status': 'error',
        'error': e.toString(),
        'serverReachable': false,
      };
    }
  }

  // Test live classes API
  static Future<Map<String, dynamic>> testLiveClassesAPI() async {
    try {
      final sessionData = await checkSession();
      if (sessionData['status'] != 'success' || !sessionData['hasToken']) {
        return {'status': 'error', 'error': 'No valid session found'};
      }

      final String? token = await SessionManager.getUserToken();
      final String? userId = await SessionManager.getUserId();
      final String? userRole = await SessionManager.getUserRole();

      String apiUrl;
      if (userRole == 'teacher') {
        apiUrl = 'http://tourpicker.sohail.codes/live-classes/teacher/$userId';
      } else {
        apiUrl = 'http://tourpicker.sohail.codes/live-classes';
      }

      final response = await http
          .get(
            Uri.parse(apiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      return {
        'status': 'success',
        'responseCode': response.statusCode,
        'responseLength': response.body.length,
        'apiUrl': apiUrl,
        'userRole': userRole,
        'userId': userId,
        'hasData': response.body.isNotEmpty,
        'responsePreview': response.body.length > 100
            ? '${response.body.substring(0, 100)}...'
            : response.body,
      };
    } catch (e) {
      return {'status': 'error', 'error': e.toString()};
    }
  }

  // Generate complete debug report
  static Future<String> generateDebugReport() async {
    final StringBuffer report = StringBuffer();

    report.writeln('=== GYANDOOT DEBUG REPORT ===');
    report.writeln('Generated at: ${DateTime.now()}');
    report.writeln('');

    // Session Check
    report.writeln('--- SESSION CHECK ---');
    final sessionData = await checkSession();
    sessionData.forEach((key, value) {
      report.writeln('$key: $value');
    });
    report.writeln('');

    // API Connectivity Check
    report.writeln('--- API CONNECTIVITY CHECK ---');
    final apiData = await checkAPIConnectivity();
    apiData.forEach((key, value) {
      report.writeln('$key: $value');
    });
    report.writeln('');

    // Live Classes API Test
    report.writeln('--- LIVE CLASSES API TEST ---');
    final liveClassesData = await testLiveClassesAPI();
    liveClassesData.forEach((key, value) {
      report.writeln('$key: $value');
    });
    report.writeln('');

    report.writeln('=== END OF REPORT ===');

    return report.toString();
  }

  // Print debug report to console
  static Future<void> printDebugReport() async {
    final report = await generateDebugReport();
    print(report);
  }
}
