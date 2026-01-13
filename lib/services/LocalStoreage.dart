import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsHelper {
  static final SharedPrefsHelper _instance = SharedPrefsHelper._internal();
  late SharedPreferences _prefs;

  // Private constructor
  SharedPrefsHelper._internal();

  // Factory to return same instance
  factory SharedPrefsHelper() {
    return _instance;
  }

  // Initialize prefs (call this once in main.dart)
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Save String
  Future<void> setString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  // Get String
  String? getString(String key) {
    return _prefs.getString(key);
  }

  // Save Int
  Future<void> setInt(String key, int value) async {
    await _prefs.setInt(key, value);
  }

  // Get Int
  int? getInt(String key) {
    return _prefs.getInt(key);
  }

  // Save Bool
  Future<void> setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  // Get Bool
  bool? getBool(String key) {
    return _prefs.getBool(key);
  }

  // Save Double
  Future<void> setDouble(String key, double value) async {
    await _prefs.setDouble(key, value);
  }

  // Get Double
  double? getDouble(String key) {
    return _prefs.getDouble(key);
  }

  // Save List<String>
  Future<void> setStringList(String key, List<String> value) async {
    await _prefs.setStringList(key, value);
  }

  // Get List<String>
  List<String>? getStringList(String key) {
    return _prefs.getStringList(key);
  }

  // Remove single key
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  // Clear all data
  Future<void> clear() async {
    await _prefs.clear();
  }
}
