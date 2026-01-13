import 'dart:convert';
import 'package:http/http.dart' as http;
import '../const/AppConst.dart';
import '../services/session_manager.dart';

class PaymentService {
  static const String baseUrl = AppConst.apiBaseUrl;
  static const String razorpayLiveKey = 'rzp_live_Ri2xw3RMtdRDu0';

  // Create payment order for book
  static Future<Map<String, dynamic>> createBookOrder(String bookId) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print("🔄 Creating payment order for book: $bookId");

      final response = await http.post(
        Uri.parse('$baseUrl/books/create-order'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'bookId': bookId}),
      );

      print("📊 Create Order Response Status: ${response.statusCode}");
      print("📝 Create Order Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(
          errorData['message'] ?? 'Failed to create payment order',
        );
      }
    } catch (e) {
      print("❌ Payment order creation error: ${e.toString()}");
      throw Exception('Error creating payment order: ${e.toString()}');
    }
  }

  // Verify payment after completion
  static Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String bookId,
  }) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print("🔍 Verifying payment for order: $razorpayOrderId");

      final response = await http.post(
        Uri.parse('$baseUrl/books/verify-payment'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'razorpay_order_id': razorpayOrderId,
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_signature': razorpaySignature,
          'bookId': bookId,
        }),
      );

      print("✅ Verify Payment Response Status: ${response.statusCode}");
      print("📋 Verify Payment Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Payment verification failed');
      }
    } catch (e) {
      print("❌ Payment verification error: ${e.toString()}");
      throw Exception('Error verifying payment: ${e.toString()}');
    }
  }

  // Create payment order for teacher fee
  static Future<Map<String, dynamic>> createTeacherFeeOrder({
    required String teacherId,
    required double amount,
  }) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print(
        "🔄 Creating teacher fee payment order for teacher: $teacherId, amount: $amount",
      );

      final response = await http.post(
        Uri.parse('$baseUrl/payments/teacher-fee/create-order'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'teacherId': teacherId,
          'amount': amount,
          'currency': 'INR',
          'description': 'Monthly teacher fee payment',
        }),
      );

      print("📊 Teacher Fee Order Response Status: ${response.statusCode}");
      print("📝 Teacher Fee Order Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(
          errorData['message'] ?? 'Failed to create teacher fee order',
        );
      }
    } catch (e) {
      print("❌ Teacher fee order creation error: ${e.toString()}");
      throw Exception('Error creating teacher fee order: ${e.toString()}');
    }
  }

  // Verify teacher fee payment after completion
  static Future<Map<String, dynamic>> verifyTeacherFeePayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String teacherId,
  }) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print("🔍 Verifying teacher fee payment for order: $razorpayOrderId");

      final response = await http.post(
        Uri.parse('$baseUrl/payments/teacher-fee/verify'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'razorpay_order_id': razorpayOrderId,
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_signature': razorpaySignature,
          'teacherId': teacherId,
        }),
      );

      print(
        "✅ Verify Teacher Fee Payment Response Status: ${response.statusCode}",
      );
      print("📋 Verify Teacher Fee Payment Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(
          errorData['message'] ?? 'Teacher fee payment verification failed',
        );
      }
    } catch (e) {
      print("❌ Teacher fee payment verification error: ${e.toString()}");
      throw Exception('Error verifying teacher fee payment: ${e.toString()}');
    }
  }

  // Create payment order for YouTube subscription
  static Future<Map<String, dynamic>> createSubscriptionOrder({
    required String planId,
  }) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print("🔄 Creating subscription order for planId: $planId");

      final response = await http.post(
        Uri.parse('$baseUrl/subscription/create-order'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'planId': planId}),
      );

      print("📊 Subscription Order Response Status: ${response.statusCode}");
      print("📝 Subscription Order Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(
          errorData['message'] ?? 'Failed to create subscription order',
        );
      }
    } catch (e) {
      print("❌ Subscription order creation error: ${e.toString()}");
      throw Exception('Error creating subscription order: ${e.toString()}');
    }
  }

  // Verify subscription payment after completion
  static Future<Map<String, dynamic>> verifySubscriptionPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String planId,
  }) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print("🔍 Verifying subscription payment for order: $razorpayOrderId");

      final response = await http.post(
        Uri.parse('$baseUrl/subscription/verify-payment'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'razorpay_order_id': razorpayOrderId,
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_signature': razorpaySignature,
          'planId': planId,
        }),
      );

      print(
        "✅ Verify Subscription Payment Response Status: ${response.statusCode}",
      );
      print("📋 Verify Subscription Payment Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(
          errorData['message'] ?? 'Subscription payment verification failed',
        );
      }
    } catch (e) {
      print("❌ Subscription payment verification error: ${e.toString()}");
      throw Exception('Error verifying subscription payment: ${e.toString()}');
    }
  }

  // Check subscription status (my-subscription endpoint)
  static Future<Map<String, dynamic>> checkSubscriptionStatus() async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print("🔍 Checking subscription status");

      final response = await http.get(
        Uri.parse('$baseUrl/subscription/my-subscription'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print("📊 Subscription Status Response Status: ${response.statusCode}");
      print("📋 Subscription Status Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // Handle the ACTUAL API response structure from logs
        bool hasActive = false;
        Map<String, dynamic>? subscriptionData;

        // Check direct fields from the actual API response
        if (responseData['subscribed'] == true ||
            responseData['isActive'] == true ||
            (responseData['success'] == true && responseData['plan'] != null)) {
          hasActive = true;

          // Build subscription data from response
          subscriptionData = {
            'isActive': responseData['isActive'] ?? true,
            'subscribed': responseData['subscribed'] ?? true,
            'plan': responseData['plan'],
            'startDate': responseData['startDate'],
            'endDate': responseData['endDate'],
            'success': responseData['success'],
          };
        }

        print("🔍 FIXED PARSING - Subscription status: $hasActive");
        print("📊 FIXED PARSING - Subscription data: $subscriptionData");

        return {
          'hasActiveSubscription': hasActive,
          'subscription': subscriptionData,
        };
      } else if (response.statusCode == 404) {
        // No subscription found
        return {
          'hasActiveSubscription': false,
          'message': 'No active subscription found',
        };
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(
          errorData['message'] ?? 'Failed to check subscription status',
        );
      }
    } catch (e) {
      print("❌ Subscription status check error: ${e.toString()}");
      // Return no subscription on error for safety
      return {'hasActiveSubscription': false, 'error': e.toString()};
    }
  }

  // Get available plans
  static Future<List<Map<String, dynamic>>> getPlans() async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      print("🔍 Fetching available plans");

      final response = await http.get(
        Uri.parse('$baseUrl/plans'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print("📊 Plans Response Status: ${response.statusCode}");
      print("📋 Plans Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(responseData['plans'] ?? []);
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to fetch plans');
      }
    } catch (e) {
      print("❌ Plans fetch error: ${e.toString()}");
      throw Exception('Error fetching plans: ${e.toString()}');
    }
  }
}
