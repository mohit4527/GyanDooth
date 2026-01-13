import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/booking_model.dart';
import '../const/AppConst.dart';
import 'session_manager.dart';

class BookingApiService {
  static const String baseUrl = AppConst.apiBaseUrl;

  static Future<BookingResponse> createBooking(BookingRequest request) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/booking'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(request.toJson()),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return BookingResponse.fromJson(responseData);
      } else {
        throw Exception(responseData['message'] ?? 'Failed to create booking');
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }

  static Future<TeacherBookingsResponse> getTeacherBookings() async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print('═══════════════════════════════════════════════════════════════');
      print('🚀 === TEACHER PURCHASES API REQUEST ===');
      print('📍 Endpoint: $baseUrl/booking/teacher/purchases');
      print('🔑 Token: ${token.substring(0, 20)}...');
      print('═══════════════════════════════════════════════════════════════');

      final response = await http.get(
        Uri.parse('$baseUrl/booking/teacher/purchases'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('═══════════════════════════════════════════════════════════════');
      print('📥 === TEACHER PURCHASES API RESPONSE ===');
      print('📊 Status Code: ${response.statusCode}');
      print('📦 Response Body: ${response.body}');
      print('═══════════════════════════════════════════════════════════════');

      // Check if response is HTML (error page) instead of JSON
      if (response.body.trim().startsWith('<!DOCTYPE') ||
          response.body.trim().startsWith('<html') ||
          response.body.trim().startsWith('<')) {
        print('❌ ERROR: Server returned HTML instead of JSON!');
        throw Exception(
          'Server returned HTML instead of JSON. API endpoint may not exist or server error occurred. Status: ${response.statusCode}',
        );
      }

      final responseData = jsonDecode(response.body);
      print('✅ JSON Parsed Successfully!');
      print('📊 Success: ${responseData['success']}');
      print('📊 Count: ${responseData['count'] ?? 0}');
      print('📊 Keys in response: ${responseData.keys.toList()}');

      if (response.statusCode == 200) {
        // Handle different keys from API: 'students', 'bookings', or 'purchases'
        if (responseData['students'] != null) {
          print(
            '📦 Found "students" key with ${responseData['students'].length} items',
          );
          responseData['bookings'] = responseData['students'];
          responseData['count'] = responseData['students'].length;
        } else if (responseData['purchases'] != null) {
          print(
            '📦 Found "purchases" key with ${responseData['purchases'].length} items',
          );
          responseData['bookings'] = responseData['purchases'];
          responseData['count'] = responseData['purchases'].length;
        }
        final result = TeacherBookingsResponse.fromJson(responseData);
        print(
          '✅ Successfully parsed ${result.bookings.length} bookings/students',
        );
        return result;
      } else {
        print('❌ API Error: ${responseData['message']}');
        throw Exception(
          responseData['message'] ?? 'Failed to fetch teacher bookings',
        );
      }
    } catch (e) {
      print('💥 EXCEPTION in getTeacherBookings: $e');
      throw Exception('Network error: ${e.toString()}');
    }
  }

  static Future<bool> updateBookingStatus(
    String bookingId,
    String status,
  ) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final response = await http.put(
        Uri.parse('$baseUrl/booking/$bookingId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return true;
      } else {
        throw Exception(
          responseData['message'] ?? 'Failed to update booking status',
        );
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }

  static Future<StudentBookingsResponse> getStudentBookings() async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/booking/student/my'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return StudentBookingsResponse.fromJson(responseData);
      } else {
        throw Exception(
          responseData['message'] ?? 'Failed to fetch student bookings',
        );
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }

  // 🔥 NEW: Find booking ID between teacher and student for attendance
  static Future<String?> findBookingBetweenTeacherStudent(
    String teacherId,
    String studentId,
  ) async {
    print('🔍 DEBUG: findBookingBetweenTeacherStudent called');
    print('🔍 DEBUG: teacherId: $teacherId');
    print('🔍 DEBUG: studentId: $studentId');

    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      // Try to get teacher bookings first
      final teacherResponse = await http.get(
        Uri.parse('$baseUrl/booking/teacher/my'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print(
        '🔍 DEBUG: Teacher bookings response status: ${teacherResponse.statusCode}',
      );

      if (teacherResponse.statusCode == 200) {
        final teacherData = jsonDecode(teacherResponse.body);
        final bookings = teacherData['bookings'] ?? [];

        print('🔍 DEBUG: Found ${bookings.length} teacher bookings');

        // Find booking with matching student
        for (var booking in bookings) {
          final bookingStudentId =
              booking['student']?['_id'] ?? booking['studentId'];
          print(
            '🔍 DEBUG: Checking booking ${booking['_id']} with student: $bookingStudentId',
          );

          if (bookingStudentId == studentId) {
            print('✅ DEBUG: Found matching booking: ${booking['_id']}');
            return booking['_id'];
          }
        }
      }

      // If not found in teacher bookings, try a generic approach
      print('🔍 DEBUG: No booking found in teacher bookings, using fallback');

      // For now, let's create a method to use the first available booking
      // You might need to adjust this based on your actual booking structure
      return null;
    } catch (e) {
      print('❌ DEBUG: Error finding booking: $e');
      return null;
    }
  }

  /// Create order for demo or teacher booking (Razorpay Integration)
  /// Returns: { success, bookingId, orderId, amount, currency, teacherName }
  static Future<Map<String, dynamic>> createOrder({
    required String teacherId,
    required String type, // "demo" or "teacher"
  }) async {
    try {
      print('📡 Creating order for $type booking...');
      print('👨‍🏫 Teacher ID: $teacherId');

      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final requestBody = {'teacherId': teacherId, 'type': type};
      print('📤 Request Body: ${json.encode(requestBody)}');

      final response = await http.post(
        Uri.parse('$baseUrl/booking/create-order'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      print('📥 Create Order Response Status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body);
        print('✅ Order created successfully');
        print('📊 Order Data: $responseData');
        return responseData;
      } else {
        print('❌ Failed to create order: ${response.statusCode}');
        print('Response: ${response.body}');
        throw Exception('Failed to create order: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 Error in createOrder: $e');
      throw Exception('Error creating order: $e');
    }
  }

  /// Verify payment after Razorpay payment success
  /// Returns: { success, message, booking }
  static Future<Map<String, dynamic>> verifyPayment({
    required String bookingId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    try {
      print('═══════════════════════════════════════════════════════════════');
      print('📡 === VERIFY PAYMENT API CALL ===');
      print('🆔 Booking ID: $bookingId');
      print('🆔 Razorpay Order ID: $razorpayOrderId');
      print('💳 Payment ID: $razorpayPaymentId');
      print('✍️ Signature: ${razorpaySignature.substring(0, 20)}...');
      print('═══════════════════════════════════════════════════════════════');

      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('User not logged in');
      }

      final requestBody = {
        'bookingId': bookingId,
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
      };

      print('📤 Request URL: $baseUrl/booking/verify-payment');
      print('📤 Request Body: $requestBody');

      final response = await http.post(
        Uri.parse('$baseUrl/booking/verify-payment'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      print('═══════════════════════════════════════════════════════════════');
      print('📥 VERIFY PAYMENT RESPONSE');
      print('📊 Status Code: ${response.statusCode}');
      print('📦 Response Body: ${response.body}');
      print('═══════════════════════════════════════════════════════════════');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('✅ Payment verified successfully!');
        return responseData;
      } else {
        print('❌ Failed to verify payment!');
        print('Status: ${response.statusCode}');
        print('Body: ${response.body}');

        // Try to parse error message
        try {
          final errorData = json.decode(response.body);
          throw Exception(
            errorData['message'] ??
                'Failed to verify payment: ${response.statusCode}',
          );
        } catch (e) {
          throw Exception(
            'Failed to verify payment: ${response.statusCode} - ${response.body}',
          );
        }
      }
    } catch (e) {
      print('💥 Error in verifyPayment: $e');
      throw Exception('Error verifying payment: $e');
    }
  }

  /// Check if student has booked a specific teacher
  /// Returns { booked: true/false, booking: {...} } if exists
  static Future<Map<String, dynamic>?> checkTeacherBooking(
    String teacherId,
  ) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        return null;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/booking/student/check-booking/$teacherId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['booked'] == true && data['booking'] != null) {
          print('✅ Teacher $teacherId is booked');
          return {
            'booked': true,
            'teacherId': teacherId,
            'booking': data['booking'],
          };
        } else {
          print('❌ Teacher $teacherId is NOT booked');
        }
      }
      return null;
    } catch (e) {
      print('❌ Error checking booking for teacher $teacherId: $e');
      return null;
    }
  }

  /// Get all booked teachers for student
  /// Since /booking/student/my doesn't exist, we'll get bookings from /booking/my
  static Future<List<Map<String, dynamic>>> getStudentBookedTeachers() async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print('═══════════════════════════════════════════════════════════════');
      print('🚀 === GET STUDENT BOOKED TEACHERS ===');
      print('📍 Trying Endpoint: $baseUrl/booking/my');
      print('═══════════════════════════════════════════════════════════════');

      final response = await http.get(
        Uri.parse('$baseUrl/booking/my'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📥 Response Status: ${response.statusCode}');
      print('📦 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          // API can return 'bookings' or 'students' key
          final bookings = data['bookings'] ?? data['students'] ?? [];
          print('✅ Found ${bookings.length} student bookings');
          print('📊 Raw bookings data: $bookings');

          // Return raw bookings - let the provider handle teacher extraction
          return List<Map<String, dynamic>>.from(bookings);
        }
      }
      return [];
    } catch (e) {
      print('💥 Error getting booked teachers: $e');
      return [];
    }
  }
}
