import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// 🚨 LOCAL ATTENDANCE SERVICE - TEMPORARY WORKAROUND
/// This saves attendance data locally when backend is not available
/// Backend developer needs to add booking ID to students API response!
class LocalAttendanceService {
  static const String _keyPrefix = 'local_attendance_';

  /// Save attendance locally for a student
  static Future<void> saveAttendanceLocal({
    required String studentId,
    required String teacherId,
    required String date,
    required bool present,
  }) async {
    try {
      print('💾 Saving attendance locally...');
      final prefs = await SharedPreferences.getInstance();

      // Create a key for this student-teacher pair
      final key = '${_keyPrefix}${teacherId}_$studentId';

      // Get existing attendance data
      final existingData = prefs.getString(key);
      Map<String, dynamic> attendanceData = {};

      if (existingData != null) {
        attendanceData = json.decode(existingData);
      }

      // Add/update this date's attendance
      attendanceData[date] = present;

      // Save back to storage
      await prefs.setString(key, json.encode(attendanceData));

      print(
        '✅ Local attendance saved: $date = ${present ? "Present" : "Absent"}',
      );
    } catch (e) {
      print('❌ Error saving local attendance: $e');
    }
  }

  /// Get all attendance for a student from local storage
  static Future<Map<String, bool>> getAttendanceLocal({
    required String studentId,
    required String teacherId,
  }) async {
    try {
      print('📖 Reading local attendance...');
      final prefs = await SharedPreferences.getInstance();

      final key = '${_keyPrefix}${teacherId}_$studentId';
      final data = prefs.getString(key);

      if (data == null) {
        print('📭 No local attendance found');
        return {};
      }

      final Map<String, dynamic> jsonData = json.decode(data);
      final Map<String, bool> attendance = {};

      jsonData.forEach((date, present) {
        attendance[date] = present as bool;
      });

      print('✅ Loaded ${attendance.length} local attendance records');
      return attendance;
    } catch (e) {
      print('❌ Error reading local attendance: $e');
      return {};
    }
  }

  /// Clear all local attendance for a student
  static Future<void> clearAttendanceLocal({
    required String studentId,
    required String teacherId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '${_keyPrefix}${teacherId}_$studentId';
      await prefs.remove(key);
      print('🗑️ Local attendance cleared');
    } catch (e) {
      print('❌ Error clearing local attendance: $e');
    }
  }

  /// Sync local attendance to backend (when backend is fixed)
  static Future<void> syncToBackend({
    required String studentId,
    required String teacherId,
    String? bookingId,
  }) async {
    // TODO: Implement sync when backend provides booking ID
    print('⏳ Sync to backend - waiting for backend booking ID support');
  }
}
