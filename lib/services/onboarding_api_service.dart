import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:gyan_dooth/const/AppConst.dart';
import 'package:gyan_dooth/services/LocalStoreage.dart';
import 'package:gyan_dooth/services/session_manager.dart';

class OnboardingApiService {
  // Fetch boards from API
  static Future<List<Map<String, dynamic>>> fetchBoards() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConst.apiBaseUrl}/boards/name'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception("Failed to load boards");
      }
    } catch (e) {
      throw Exception("Error loading boards: ${e.toString()}");
    }
  }

  // Fetch mediums for a specific board
  static Future<List<String>> fetchMediums(String boardId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConst.apiBaseUrl}/boards/$boardId/mediums'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<String>.from(data['data']);
      } else {
        throw Exception("Failed to load mediums");
      }
    } catch (e) {
      throw Exception("Error loading mediums: ${e.toString()}");
    }
  }

  // Fetch classes for a specific board
  static Future<List<String>> fetchClasses(String boardId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConst.apiBaseUrl}/classes/board/$boardId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("Classes API Response: $data");

        if (data['classes'] != null) {
          return List<String>.from(data['classes']);
        } else if (data['data'] != null && data['data']['classes'] != null) {
          return List<String>.from(data['data']['classes']);
        } else if (data['data'] != null && data['data'] is List) {
          return List<String>.from(data['data']);
        } else if (data is List) {
          return List<String>.from(data);
        } else {
          throw Exception("Unexpected response format: $data");
        }
      } else {
        throw Exception(
          "Failed to load classes - Status: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Error loading classes: ${e.toString()}");
    }
  }

  // Send OTP
  static Future<bool> sendOTP(String phone) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConst.apiBaseUrl}/auth/request-otp'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': phone}),
      );

      if (response.statusCode == 200) {
        print('✅ OTP sent successfully to $phone');
        return true;
      } else {
        print('❌ Failed to send OTP: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      throw Exception("Error sending OTP: ${e.toString()}");
    }
  }

  // Verify OTP and return token
  static Future<Map<String, dynamic>?> verifyOTP(String phone, String otp) async {
    try {
      print('🔍 Verifying OTP for phone: $phone');
      
      final response = await http.post(
        Uri.parse('${AppConst.apiBaseUrl}/auth/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': phone, 'otp': otp}),
      );

      print('📡 OTP Verification Response Status: ${response.statusCode}');
      print('📡 OTP Verification Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Extract token from response
        String? token;
        if (data['token'] != null) {
          token = data['token'];
        } else if (data['data'] != null && data['data']['token'] != null) {
          token = data['data']['token'];
        }

        if (token != null && token.isNotEmpty) {
          print('✅ OTP verified successfully');
          print('🔑 Token received: ${token.substring(0, 20)}...');
          
          // Save token temporarily
          await SharedPrefsHelper().setString(AppConst.token, token);
          
          return {
            'success': true,
            'token': token,
            'data': data,
          };
        } else {
          print('⚠️ OTP verified but no token in response');
          return {
            'success': true,
            'token': null,
            'data': data,
          };
        }
      } else {
        print('❌ OTP verification failed: ${response.statusCode}');
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Invalid OTP');
      }
    } catch (e) {
      print('❌ Error verifying OTP: ${e.toString()}');
      throw Exception("Error verifying OTP: ${e.toString()}");
    }
  }

  // Register Student
  static Future<Map<String, dynamic>> registerStudent(
    Map<String, dynamic> studentData,
  ) async {
    try {
      print('📝 Registering student: ${studentData['name']}');
      
      final response = await http.post(
        Uri.parse('${AppConst.apiBaseUrl}/students/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(studentData),
      );

      print('📡 Student Registration Status: ${response.statusCode}');
      print('📡 Student Registration Response: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);

        String? token = data['token'];
        String? userId = data['data']?['_id'];
        String? userName = data['data']?['name'] ?? studentData['name'];

        print('🔍 Extracted token: ${token != null ? "✅ Found (${token.substring(0, 20)}...)" : "❌ Missing"}');
        print('🔍 Extracted userId: ${userId ?? "❌ Missing"}');
        print('🔍 Extracted userName: ${userName ?? "❌ Missing"}');

        if (token != null && userId != null && userName != null) {
          await SessionManager.saveLoginSession(
            role: 'student',
            token: token,
            userId: userId,
            userName: userName,
            phone: studentData['phone'],
          );
          print('✅ Student session saved successfully');
        } else {
          print('⚠️ Missing token or user data in registration response');
        }

        return data;
      } else {
        final responseData = json.decode(response.body);
        throw Exception(responseData['message'] ?? 'Registration failed');
      }
    } catch (e) {
      print('❌ Error registering student: ${e.toString()}');
      throw Exception("Error registering student: ${e.toString()}");
    }
  }

  // Register Teacher - Updated with location support
static Future<Map<String, dynamic>> registerTeacher(
  Map<String, dynamic> teacherData,
) async {
  try {
    print('📝 === STARTING TEACHER REGISTRATION ===');
    print('🔑 Verification token available: true');
    print('📍 Location: lat=${teacherData['lat']}, lng=${teacherData['lng']}');
    
    print('📤 Sending teacher registration data...');
    print('📍 Location in payload: ${teacherData['address']} (${teacherData['lat']}, ${teacherData['lng']})');
    print('📋 Mode: ${teacherData['mode']} (Type: ${teacherData['mode'].runtimeType})');
    print('📝 Registering teacher: ${teacherData['name']}');
    
    final response = await http.post(
      Uri.parse('${AppConst.apiBaseUrl}/teachers/register'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(teacherData),
    );

    print('📡 Teacher Registration Status: ${response.statusCode}');
    print('📡 Teacher Registration Response: ${response.body}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = json.decode(response.body);

      String? token = data['token'];
      String? userId = data['data']?['_id'];
      String? userName = data['data']?['name'] ?? teacherData['name'];
      bool adminVerified = data['data']?['adminVerified'] ?? false;
      bool requiresVerification = data['message']?.toString().toLowerCase().contains('verification') ?? false;

      print('🔍 Extracted token: ${token != null ? "✅ Found (${token.substring(0, 20)}...)" : "❌ Missing"}');
      print('🔍 Extracted userId: $userId');
      print('🔍 Admin verified: $adminVerified');
      print('🔍 Requires admin verification: $requiresVerification');

      // ✅ Case 1: Token exists AND admin verified - Full login
      if (token != null && token.isNotEmpty && adminVerified) {
        await SessionManager.saveLoginSession(
          role: 'teacher',
          token: token,
          userId: userId!,
          userName: userName!,
          phone: teacherData['phone'],
        );
        print('✅ Teacher session saved successfully - APPROVED & CAN LOGIN');
        
        return {
          ...data,
          'status': 'approved',
          'canLogin': true,
        };
      } 
      // ✅ Case 2: No token OR not admin verified - Pending state
      else if (!adminVerified || token == null) {
        print('⚠️ Teacher registration pending admin verification');
        
        // Save pending teacher info for later login attempts
        final prefs = SharedPrefsHelper();
        if (userId != null) await prefs.setString('pending_teacher_id', userId);
        if (userName != null) await prefs.setString('pending_teacher_name', userName);
        await prefs.setString('pending_teacher_phone', teacherData['phone']);
        await prefs.setBool('pending_teacher_verification', true);
        
        return {
          ...data,
          'status': 'pending_verification',
          'canLogin': false,
          'userId': userId,
          'userName': userName,
          'message': 'Registration successful! Your account is pending admin approval. You will receive a notification once verified.',
        };
      }
      // ✅ Case 3: Edge case - has token but not verified
      else {
        print('⚠️ Unusual state: Token exists but admin verification pending');
        return {
          ...data,
          'status': 'pending_verification',
          'canLogin': false,
        };
      }
    } else if (response.statusCode == 400) {
      final responseData = json.decode(response.body);
      if (responseData['error']?.toString().toLowerCase().contains('already exists') ?? false) {
        throw Exception('Teacher with this phone number already exists. Please try logging in.');
      }
      throw Exception(responseData['error'] ?? responseData['message'] ?? 'Registration failed');
    } else if (response.statusCode == 500) {
      final responseData = json.decode(response.body);
      print('🔥 Server Error Details: $responseData');
      throw Exception('Server error. Please check your data and try again.');
    } else {
      final responseData = json.decode(response.body);
      throw Exception(responseData['message'] ?? responseData['error'] ?? 'Registration failed');
    }
  } catch (e) {
    print('❌ Error registering teacher: ${e.toString()}');
    rethrow;
  }
}

}