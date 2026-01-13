import 'package:flutter/material.dart';
import 'package:gyan_dooth/const/AppConst.dart';
import 'package:gyan_dooth/screens/onboarding_screen.dart';
import 'package:gyan_dooth/screens/teacher/teacher_home_screen.dart';
import 'package:gyan_dooth/screens/student/student_home_screen.dart';
import 'package:gyan_dooth/screens/forgot_password_screen.dart';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;
  bool isPasswordVisible = false;
  String? selectedRole;

  // Role options
  final List<String> roles = ["parent", "teacher", "student"];

  // Login API
  Future<void> login() async {
    if (selectedRole == null) {
      _showSnackBar("Please select your role");
      return;
    }

    if (phoneController.text.trim().isEmpty) {
      _showSnackBar("Please enter phone number");
      return;
    }

    if (passwordController.text.trim().isEmpty) {
      _showSnackBar("Please enter password");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // 🔥 Get FCM Token
      String? fcmToken;
      try {
        fcmToken = await FirebaseMessaging.instance.getToken();
        print(
          '🎯 FCM Token obtained for login: ${fcmToken?.substring(0, 20)}...',
        );
      } catch (e) {
        print('⚠️ Could not get FCM token: $e');
        // Continue with login even if FCM token fails
      }

      String endpoint;
      if (selectedRole == 'student') {
        endpoint = '/students/login';
      } else if (selectedRole == 'teacher') {
        endpoint = '/teachers/login';
      } else {
        endpoint = '/parents/login';
      }

      final url = '${AppConst.apiBaseUrl}$endpoint';

      final requestBody = {
        'phone': phoneController.text.trim(),
        'password': passwordController.text.trim(),
        if (fcmToken != null)
          'fcmToken': fcmToken, // Add FCM token if available
      };

      print('═══════════════════════════════════════');
      print('🚀 === LOGIN REQUEST DEBUG ===');
      print('URL: $url');
      print('Role: $selectedRole');
      print('📱 Phone (raw): "${phoneController.text}"');
      print('📱 Phone (trimmed): "${phoneController.text.trim()}"');
      print('📱 Phone length: ${phoneController.text.trim().length}');
      print('🔐 Password (raw): "${passwordController.text}"');
      print('🔐 Password (trimmed): "${passwordController.text.trim()}"');
      print('🔐 Password length: ${passwordController.text.trim().length}');
      print(
        '🔔 FCM Token: ${fcmToken != null ? "Included ✅" : "Not available ⚠️"}',
      );
      print('📦 Request Body JSON: ${json.encode(requestBody)}');
      print('═══════════════════════════════════════');

      // 🔥 ADD TIMEOUT TO PREVENT CONNECTION ABORT
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(requestBody),
          )
          .timeout(
            Duration(seconds: 30), // 30 second timeout
            onTimeout: () {
              throw Exception(
                'Connection timeout - Please check your internet connection',
              );
            },
          );

      print('═══════════════════════════════════════');
      print('📥 === RESPONSE ===');
      print('Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');
      print('═══════════════════════════════════════');

      if (response.statusCode == 200) {
        // Check if response is JSON
        if (!response.body.startsWith('{') && !response.body.startsWith('[')) {
          _showSnackBar('Server error: Invalid response format');
          setState(() {
            isLoading = false;
          });
          return;
        }

        final responseData = json.decode(response.body);

        String token = responseData['token'] ?? '';

        Map<String, dynamic> userData = {};
        String userId = '';
        String userName = '';

        if (selectedRole == 'student') {
          userData = responseData['student'] ?? {};
          userId = userData['_id'] ?? '';
          userName = userData['name'] ?? '';
        } else if (selectedRole == 'teacher') {
          userData = responseData['teacher'] ?? responseData['data'] ?? {};
          userId = userData['_id'] ?? '';
          userName = userData['name'] ?? '';
        } else if (selectedRole == 'parent') {
          userData = responseData['parent'] ?? responseData['data'] ?? {};
          userId = userData['_id'] ?? '';
          userName = userData['name'] ?? '';
        }

        print('✅ LOGIN SUCCESS');
        print('User: $userName (ID: $userId)');

        if (token.isEmpty || userId.isEmpty) {
          _showSnackBar("Login failed: Invalid response data");
          setState(() {
            isLoading = false;
          });
          return;
        }

        await SessionManager.saveLoginSession(
          role: selectedRole!,
          token: token,
          userId: userId,
          userName: userName,
          phone: phoneController.text.trim(),
        );

        // 🔔 Subscribe to FCM topics based on role
        try {
          await FirebaseMessaging.instance.subscribeToTopic('all_users');
          print('✅ Subscribed to topic: all_users');

          if (selectedRole == 'teacher') {
            await FirebaseMessaging.instance.subscribeToTopic('teachers');
            print('✅ Subscribed to topic: teachers');
          } else if (selectedRole == 'student') {
            await FirebaseMessaging.instance.subscribeToTopic('students');
            print('✅ Subscribed to topic: students');
          } else if (selectedRole == 'parent') {
            await FirebaseMessaging.instance.subscribeToTopic('parents');
            print('✅ Subscribed to topic: parents');
          }

          print('🎯 User will receive $selectedRole notifications');
        } catch (e) {
          print('⚠️ Could not subscribe to topics: $e');
          // Continue even if topic subscription fails
        }

        _showSnackBar("Login successful!");

        Future.delayed(const Duration(seconds: 1), () {
          if (selectedRole == 'teacher') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const TeacherHomeScreen(),
              ),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const StudentHomeScreen(),
              ),
            );
          }
        });
      } else {
        String errorMessage = 'Login failed';

        // Check if response is JSON before decoding
        if (response.body.startsWith('{') || response.body.startsWith('[')) {
          try {
            final responseData = json.decode(response.body);
            errorMessage = responseData['message'] ?? 'Invalid credentials';
          } catch (e) {
            errorMessage = 'Invalid credentials';
          }
        } else if (response.statusCode == 503) {
          errorMessage =
              'Server is temporarily unavailable. Please try again later.';
        } else if (response.statusCode >= 500) {
          errorMessage = 'Server error. Please try again later.';
        } else {
          errorMessage = 'Invalid credentials';
        }

        _showSnackBar(errorMessage);
        print("❌ Login failed: $errorMessage");
      }
    } catch (e) {
      // 🔥 IMPROVED ERROR HANDLING
      String errorMessage;

      if (e.toString().contains('timeout') ||
          e.toString().contains('Connection timeout')) {
        errorMessage =
            "⏱️ Connection timeout! Please check your internet and try again.";
      } else if (e.toString().contains('connection abort') ||
          e.toString().contains('Software caused connection abort')) {
        errorMessage =
            "🌐 Network error! Server may be down. Please try again in a moment.";
      } else if (e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup')) {
        errorMessage =
            "📡 No internet connection! Please check your WiFi/Mobile data.";
      } else {
        errorMessage = "❌ Error: ${e.toString()}";
      }

      _showSnackBar(errorMessage);
      print("💥 Exception: $e");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFE11D48),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE11D48),
        title: const Text('Login', style: TextStyle(color: Colors.white)),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.help_outline, color: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),

              // Header Card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                color: const Color(0xFFE11D48),
                elevation: 8,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: const [
                      Text("🎓", style: TextStyle(fontSize: 44)),
                      SizedBox(height: 12),
                      Text(
                        "Welcome Back!",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 6),
                      Text(
                        "Sign in to continue teaching and earning",
                        style: TextStyle(color: Colors.white70),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // Login Form
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 4,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Login to Your Account",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Role Selection
                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        onChanged: (newValue) {
                          setState(() {
                            selectedRole = newValue;
                          });
                        },
                        decoration: InputDecoration(
                          labelText: "Select Your Role",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE11D48),
                              width: 2,
                            ),
                          ),
                        ),
                        items: roles.map((role) {
                          return DropdownMenuItem<String>(
                            value: role,
                            child: Text(
                              role[0].toUpperCase() + role.substring(1),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),

                      // Phone Number Field
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: "Phone Number",
                          hintText: "Enter your phone number",
                          prefixIcon: const Icon(
                            Icons.phone,
                            color: Color(0xFFE11D48),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE11D48),
                              width: 2,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Password Field
                      TextField(
                        controller: passwordController,
                        obscureText: !isPasswordVisible,
                        decoration: InputDecoration(
                          labelText: "Password",
                          hintText: "Enter your password",
                          prefixIcon: const Icon(
                            Icons.lock,
                            color: Color(0xFFE11D48),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              isPasswordVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: const Color(0xFFE11D48),
                            ),
                            onPressed: () {
                              setState(() {
                                isPasswordVisible = !isPasswordVisible;
                              });
                            },
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE11D48),
                              width: 2,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Forgot Password
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ForgotPasswordScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            "Forgot Password?",
                            style: TextStyle(color: Color(0xFFE11D48)),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Login Button
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE11D48),
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: isLoading ? null : login,
                        icon: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.login, color: Colors.white),
                        label: Text(
                          isLoading ? "Logging in..." : "Login",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Divider
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 1,
                              color: Colors.grey.shade300,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              "OR",
                              style: TextStyle(
                                color: Colors.grey,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 1,
                              color: Colors.grey.shade300,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Create Account Button
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Color(0xFFE11D48),
                            width: 2,
                          ),
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const OnboardingScreen(),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.person_add,
                          color: Color(0xFFE11D48),
                        ),
                        label: const Text(
                          "Create New Account",
                          style: TextStyle(
                            color: Color(0xFFE11D48),
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // Additional Info Card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 2,
                color: const Color(0xFFF97316).withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.security,
                        color: Color(0xFFF97316),
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Secure Login",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Your data is protected with industry-standard encryption",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
