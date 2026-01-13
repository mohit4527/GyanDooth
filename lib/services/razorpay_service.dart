import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'booking_api_service.dart';

class RazorpayService {
  static const String _razorpayKeyId = 'rzp_live_Ri2xw3RMtdRDu0';
  late Razorpay _razorpay;

  // Callbacks
  Function(String bookingId, Map<String, dynamic> response)? onSuccess;
  Function(String message)? onError;

  // Store bookingId for verification
  String? _currentBookingId;

  RazorpayService() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  /// Start payment process for booking
  Future<void> startPayment({
    required String teacherId,
    required String type, // "demo" or "teacher"
    required String teacherName,
    required int amount, // amount from teacher model
    required BuildContext context,
    required Function(String bookingId, Map<String, dynamic> response)
    onPaymentSuccess,
    required Function(String message) onPaymentError,
  }) async {
    try {
      print('═══════════════════════════════════════════════════════════════');
      print('🚀 === STARTING RAZORPAY PAYMENT ===');
      print('👨‍🏫 Teacher ID: $teacherId');
      print('📋 Type: $type');
      print('💰 Amount: ₹$amount');
      print('═══════════════════════════════════════════════════════════════');

      this.onSuccess = onPaymentSuccess;
      this.onError = onPaymentError;

      // Step 1: Create order on backend
      print('📡 Step 1: Creating order on backend...');
      final orderData = await BookingApiService.createOrder(
        teacherId: teacherId,
        type: type,
      );

      print('📥 Order Data Response: $orderData');

      if (orderData['success'] != true) {
        throw Exception(orderData['message'] ?? 'Failed to create order');
      }

      // IMPORTANT: Store the bookingId for verification later
      _currentBookingId = orderData['bookingId'];
      final razorpayOrderData = orderData['razorpayOrder'];
      final orderId = razorpayOrderData['id'];
      final orderAmount = orderData['amount'] ?? amount;
      final currency = orderData['currency'] ?? 'INR';

      print('═══════════════════════════════════════════════════════════════');
      print('✅ ORDER CREATED SUCCESSFULLY');
      print('📦 Booking ID: $_currentBookingId');
      print('🆔 Razorpay Order ID: $orderId');
      print('💰 Amount: $orderAmount $currency');
      print('═══════════════════════════════════════════════════════════════');

      // Step 2: Open Razorpay checkout
      var options = {
        'key': _razorpayKeyId,
        'amount': orderAmount * 100, // Convert to paise
        'currency': currency,
        'name': 'Gyan Dooth',
        'description': type == 'demo'
            ? 'Demo Class Booking - $teacherName'
            : 'Teacher Booking - $teacherName',
        'order_id': orderId,
        'prefill': {
          // 'contact': userPhone, // Can add from session
          // 'email': userEmail, // Can add from session
        },
        'theme': {'color': '#4CAF50'},
        'notes': {
          'bookingId': _currentBookingId,
          'type': type,
          'teacherId': teacherId,
        },
      };

      print('🔓 Opening Razorpay Checkout...');
      _razorpay.open(options);
    } catch (e) {
      print('═══════════════════════════════════════════════════════════════');
      print('❌ ERROR STARTING PAYMENT: $e');
      print('═══════════════════════════════════════════════════════════════');
      if (onPaymentError != null) {
        onPaymentError!(e.toString());
      }
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    print('═══════════════════════════════════════════════════════════════');
    print('✅ === RAZORPAY PAYMENT SUCCESS ===');
    print('💳 Payment ID: ${response.paymentId}');
    print('🆔 Razorpay Order ID: ${response.orderId}');
    print('✍️ Signature: ${response.signature}');
    print('📦 Stored Booking ID: $_currentBookingId');
    print('═══════════════════════════════════════════════════════════════');

    try {
      // Use the stored bookingId, NOT the orderId!
      final bookingId = _currentBookingId ?? '';

      if (bookingId.isEmpty) {
        throw Exception('Booking ID not found! Cannot verify payment.');
      }

      print('📡 Step 2: Verifying payment on backend...');
      print('🆔 Using Booking ID: $bookingId');

      // Verify payment on backend
      final verificationResult = await BookingApiService.verifyPayment(
        bookingId: bookingId,
        razorpayOrderId: response.orderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );

      print('═══════════════════════════════════════════════════════════════');
      print('📥 VERIFICATION RESULT: $verificationResult');
      print('═══════════════════════════════════════════════════════════════');

      if (verificationResult['success'] == true) {
        print('✅ PAYMENT VERIFIED SUCCESSFULLY! 🎉');
        if (onSuccess != null) {
          onSuccess!(bookingId, verificationResult);
        }
      } else {
        throw Exception(
          verificationResult['message'] ?? 'Payment verification failed',
        );
      }
    } catch (e) {
      print('═══════════════════════════════════════════════════════════════');
      print('❌ ERROR VERIFYING PAYMENT: $e');
      print('═══════════════════════════════════════════════════════════════');
      if (onError != null) {
        onError!('Payment verification failed: $e');
      }
    } finally {
      // Clear the stored bookingId
      _currentBookingId = null;
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print('═══════════════════════════════════════════════════════════════');
    print('❌ === RAZORPAY PAYMENT FAILED ===');
    print('Code: ${response.code}');
    print('Message: ${response.message}');
    print('═══════════════════════════════════════════════════════════════');

    // Clear the stored bookingId
    _currentBookingId = null;

    if (onError != null) {
      onError!('Payment failed: ${response.message}');
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    print('🔗 External wallet selected: ${response.walletName}');
    // Handle external wallet if needed
  }

  void dispose() {
    _currentBookingId = null;
    _razorpay.clear();
  }
}
