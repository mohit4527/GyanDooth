import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../models/book_model.dart';
import '../../services/payment_service.dart';
import '../../services/session_manager.dart';
import '../../theme/app_theme.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final Book book;

  const PaymentScreen({super.key, required this.book});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _isProcessingPayment = false;
  String? _paymentError;
  late Razorpay _razorpay;
  String? _currentOrderId;

  @override
  void initState() {
    super.initState();
    _initializeRazorpay();
  }

  void _initializeRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    super.dispose();
    _razorpay.clear(); // Clean up Razorpay instance
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print('🎉 Payment Success: ${response.paymentId}');
    print('📧 Order ID: ${response.orderId}');
    print('🔐 Signature: ${response.signature}');

    setState(() {
      _isProcessingPayment = true;
    });

    // Verify payment with backend
    _verifyPayment(response);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print('❌ Payment Error: ${response.code} - ${response.message}');
    setState(() {
      _isProcessingPayment = false;
      _paymentError = response.message ?? 'Payment failed. Please try again.';
    });
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    print('🏦 External Wallet: ${response.walletName}');
    setState(() {
      _isProcessingPayment = false;
      _paymentError = 'External wallet payments not supported yet.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        title: const Text(
          'Complete Payment',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        ),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Payment Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.lightGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [AppColors.defaultShadow],
              ),
              child: Column(
                children: [
                  Icon(Icons.payment, size: 48, color: AppColors.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Secure Payment',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your payment is secure and goes directly to admin',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Book Details Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.lightGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [AppColors.defaultShadow],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.book, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Book Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Book Image and Info
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Book Image
                      Container(
                        width: 80,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppColors.backgroundSecondary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.2),
                          ),
                        ),
                        child: widget.book.images.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  'http://tourpicker.sohail.codes${widget.book.images.first}',
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return _buildBookPlaceholder();
                                  },
                                ),
                              )
                            : _buildBookPlaceholder(),
                      ),
                      const SizedBox(width: 16),

                      // Book Info
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.book.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'by ${widget.book.author}',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '₹${widget.book.price}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Payment Summary
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.lightGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [AppColors.defaultShadow],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.receipt, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Payment Summary',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildSummaryRow('Book Price', '₹${widget.book.price}'),
                  _buildSummaryRow('Processing Fee', '₹0'),
                  const Divider(),
                  _buildSummaryRow(
                    'Total Amount',
                    '₹${widget.book.price}',
                    isTotal: true,
                  ),
                ],
              ),
            ),

            if (_paymentError != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: AppColors.danger),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        _paymentError!,
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Payment Button
            Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: _isProcessingPayment
                    ? null
                    : AppColors.primaryGradient,
                color: _isProcessingPayment ? AppColors.textSecondary : null,
                boxShadow: [AppColors.defaultShadow],
              ),
              child: ElevatedButton(
                onPressed: _isProcessingPayment ? null : _processPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isProcessingPayment
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Processing Payment...',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.security, color: Colors.white),
                          const SizedBox(width: 12),
                          Text(
                            'Pay ₹${widget.book.price}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildBookPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.menu_book,
          size: 32,
          color: AppColors.primary.withOpacity(0.5),
        ),
        const SizedBox(height: 4),
        Text(
          'Book',
          style: TextStyle(
            color: AppColors.primary.withOpacity(0.5),
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: FontWeight.bold,
              color: isTotal ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment() async {
    setState(() {
      _isProcessingPayment = true;
      _paymentError = null;
    });

    try {
      // Step 1: Create payment order from backend
      final orderResponse = await PaymentService.createBookOrder(
        widget.book.id,
      );

      // Store order ID for verification later
      _currentOrderId = orderResponse['order']['id'];

      if (_currentOrderId == null) {
        throw Exception('Failed to get order ID from payment service');
      }

      setState(() {
        _isProcessingPayment = false; // Stop loading, show Razorpay
      });

      // Step 2: Open Razorpay payment screen
      var options = {
        'key': PaymentService
            .razorpayLiveKey, // Live Razorpay key for admin payments
        'amount': orderResponse['order']['amount'], // Amount in paise
        'name': 'GyanDoot',
        'order_id': _currentOrderId,
        'description': 'Payment for "${widget.book.title}"',
        'timeout': 300, // 5 minutes
        'prefill': {
          'contact': await _getUserPhone(),
          'email': await _getUserEmail(),
        },
        'theme': {
          'color': '#991B1B', // Your app primary color
        },
        'method': {
          'netbanking': true,
          'card': true,
          'wallet': true,
          'upi': true,
        },
      };

      _razorpay.open(options);
    } catch (e) {
      setState(() {
        _isProcessingPayment = false;
        _paymentError = _getErrorMessage(e.toString());
      });
    }
  }

  // Verify payment after Razorpay success
  Future<void> _verifyPayment(PaymentSuccessResponse response) async {
    try {
      final verificationResponse = await PaymentService.verifyPayment(
        razorpayOrderId: response.orderId!,
        razorpayPaymentId: response.paymentId!,
        razorpaySignature: response.signature!,
        bookId: widget.book.id,
      );

      setState(() {
        _isProcessingPayment = false;
      });

      // Show success dialog
      _showPaymentSuccessDialog(verificationResponse);
    } catch (e) {
      setState(() {
        _isProcessingPayment = false;
        _paymentError = _getErrorMessage(e.toString());
      });
    }
  }

  Future<String> _getUserPhone() async {
    try {
      return await SessionManager.getUserPhone() ?? '9999999999';
    } catch (e) {
      return '9999999999';
    }
  }

  Future<String> _getUserEmail() async {
    try {
      final userName = await SessionManager.getUserName() ?? 'student';
      return '${userName.toLowerCase().replaceAll(' ', '')}@gyandooth.com';
    } catch (e) {
      return 'student@gyandooth.com';
    }
  }

  String _getErrorMessage(String error) {
    error = error.replaceAll('Exception: ', '');

    if (error.contains('Payment verification failed')) {
      return 'Demo payment processing... Please wait!';
    } else if (error.contains('Network')) {
      return 'Network error. Please check your internet connection.';
    } else if (error.contains('order ID')) {
      return 'Payment initialization failed. Please try again.';
    }

    return error;
  }

  void _showPaymentSuccessDialog(Map<String, dynamic> response) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: 50,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Order Placed Successfully! 🎉',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.success,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Your order for "${widget.book.title}" has been placed successfully. The seller will contact you soon.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop(); // Close dialog
                  Navigator.of(context).pop(); // Close payment screen
                  Navigator.of(context).pop(); // Close book details dialog
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Continue Shopping',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
