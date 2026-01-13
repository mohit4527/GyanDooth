// lib/screens/student/freelance_booking_form_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../models/freelanceclassroom_model.dart';
import '../../services/freelance_api_services.dart';
import '../../services/session_manager.dart';
import '../../theme/app_theme.dart';
import '../../SuperBoard/superboard_module.dart';

class FreelanceBookingFormScreen extends ConsumerStatefulWidget {
  final FreelanceClassroom classroom;

  const FreelanceBookingFormScreen({super.key, required this.classroom});

  @override
  ConsumerState<FreelanceBookingFormScreen> createState() => 
      _FreelanceBookingFormScreenState();
}

class _FreelanceBookingFormScreenState 
    extends ConsumerState<FreelanceBookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  
  late Razorpay _razorpay;
  bool _isPurchasing = false;
  bool _isJoining = false;
  String? _currentStudentId;
  String? _currentOrderId;
  bool _agreedToTerms = false;

  @override
  void initState() {
    super.initState();
    _initRazorpay();
    _loadStudentId();
    // Pre-fill notes with classroom details
    _notesController.text = 
        'Booking for ${widget.classroom.title} - ${widget.classroom.formattedDate} at ${widget.classroom.formattedTime}';
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  Future<void> _loadStudentId() async {
    final userId = await SessionManager.getUserId();
    if (mounted) {
      setState(() {
        _currentStudentId = userId;
      });
    }
  }

  @override
  void dispose() {
    _razorpay.clear();
    _notesController.dispose();
    super.dispose();
  }

  // Handle payment success
  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    print('✅ Payment Success!');
    print('Payment ID: ${response.paymentId}');
    print('Order ID: ${response.orderId}');
    print('Signature: ${response.signature}');

    if (_currentStudentId == null || _currentOrderId == null) {
      _showToast('❌ Session error. Please try again.');
      return;
    }

    // Verify payment with backend
    try {
      setState(() => _isPurchasing = true);

      final verifyResult = await FreelanceClassroomService.verifyPayment(
        razorpayPaymentId: response.paymentId!,
        razorpayOrderId: _currentOrderId!,
        razorpaySignature: response.signature!,
        sessionId: widget.classroom.id,
        studentId: _currentStudentId!,
      );

      if (verifyResult['success'] == true) {
        _showToast('🎉 Payment verified! Booking confirmed.');
        
        // Show success dialog
        if (mounted) {
          _showSuccessDialog();
        }
      } else {
        _showToast('❌ Payment verification failed');
      }
    } catch (e) {
      print('❌ Verification error: $e');
      _showToast('❌ Verification failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isPurchasing = false);
      }
    }
  }

  // Handle payment error
  void _handlePaymentError(PaymentFailureResponse response) {
    print('❌ Payment Error: ${response.code} - ${response.message}');
    _showToast('❌ Payment failed: ${response.message}');
    
    if (mounted) {
      setState(() => _isPurchasing = false);
    }
  }

  // Handle external wallet
  void _handleExternalWallet(ExternalWalletResponse response) {
    print('🔗 External Wallet: ${response.walletName}');
    _showToast('External wallet: ${response.walletName}');
  }

  void _showToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.black87,
      textColor: Colors.white,
    );
  }

  // Show success dialog with options
  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Booking Confirmed!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🎉 Your booking has been confirmed!',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Class', widget.classroom.title),
            _buildInfoRow('Date', widget.classroom.formattedDate),
            _buildInfoRow('Time', widget.classroom.formattedTime),
            _buildInfoRow('Amount Paid', widget.classroom.formattedPrice),
            const SizedBox(height: 16),
            if (widget.classroom.isLive)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.circle, size: 12, color: Colors.green),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Class is LIVE! You can join now.',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.schedule, size: 18, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You\'ll receive a notification before the class starts.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          if (widget.classroom.isLive)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close booking form
                _joinLiveClass(); // Join the live class
              },
              icon: const Icon(Icons.video_call),
              label: const Text('Join Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close booking form
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Join live class
  Future<void> _joinLiveClass() async {
    if (_isJoining) return;
    
    setState(() => _isJoining = true);
    
    try {
      _showToast('🔄 Getting class details...');

      final token = await SessionManager.getUserToken();
      if (token == null || token.isEmpty) {
        throw Exception('User not logged in');
      }

      final response = await FreelanceClassroomService.joinLiveClass(
        sessionId: widget.classroom.id,
      );

      if (response['success'] == true) {
        final channelName = response['channelName'] as String?;
        
        if (channelName == null || channelName.isEmpty) {
          throw Exception('Invalid channel name from API');
        }
        
        print('✅ Joining channel: $channelName');
        
        _showToast('🎥 Joining live class...');
        
        if (!mounted) return;
        
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MainSessionPage(
              role: UserRole.student,
              joinRoomId: channelName,
            ),
          ),
        );
        
        _showToast('👋 Left the class');
        
      } else {
        throw Exception(response['message'] ?? 'Failed to join class');
      }
    } catch (e) {
      print('❌ Join error: $e');
      _showToast('❌ Join failed: ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  // Submit booking and initiate payment
  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_agreedToTerms) {
      _showToast('❌ Please agree to terms and conditions');
      return;
    }

    if (_currentStudentId == null) {
      _showToast('❌ Please login first');
      return;
    }

    setState(() => _isPurchasing = true);

    try {
      // Create Razorpay order
      final orderData = await FreelanceClassroomService.purchaseClassroom(
        sessionId: widget.classroom.id,
        studentId: _currentStudentId!,
      );

      if (orderData['success'] == true && orderData['order'] != null) {
        final order = orderData['order'];
        _currentOrderId = order['id'];

        // Get user details
        final userName = await SessionManager.getUserName() ?? 'Student';
        final userPhone = await SessionManager.getUserPhone() ?? '';
        

        // Open Razorpay checkout
        var options = {
          'key': 'rzp_live_Ri2xw3RMtdRDu0', // Your Razorpay key
          'amount': order['amount'],
          'currency': order['currency'],
          'name': 'GyanDoot',
          'description': widget.classroom.title,
          'order_id': order['id'],
          'prefill': {
            'name': userName,
            'contact': userPhone,
            
          },
          'theme': {
            'color': '#E11D48',
          },
          'notes': {
            'classroom_id': widget.classroom.id,
            'student_id': _currentStudentId!,
            'class_title': widget.classroom.title,
          },
        };

        _razorpay.open(options);
      } else {
        throw Exception('Failed to create order');
      }
    } catch (e) {
      print('❌ Booking error: $e');
      _showToast('❌ Booking failed: $e');
      setState(() => _isPurchasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classroom = widget.classroom;
    final hasPurchased = _currentStudentId != null && 
                        classroom.hasPurchased(_currentStudentId!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Live Class'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF5F5), Color(0xFFFFF1E6)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Classroom Info Card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.white.withOpacity(0.2),
                              child: Text(
                                classroom.teacher?.name.isNotEmpty == true
                                    ? classroom.teacher!.name[0].toUpperCase()
                                    : 'T',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    classroom.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'by ${classroom.teacher?.name ?? 'Teacher'}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (classroom.isLive)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.circle, 
                                         color: Colors.white, 
                                         size: 8),
                                    SizedBox(width: 4),
                                    Text(
                                      'LIVE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Divider(color: Colors.white.withOpacity(0.3)),
                        const SizedBox(height: 12),
                        _buildClassroomDetail(
                          Icons.school,
                          'Subject',
                          classroom.subject,
                        ),
                        _buildClassroomDetail(
                          Icons.calendar_today,
                          'Date',
                          classroom.formattedDate,
                        ),
                        _buildClassroomDetail(
                          Icons.access_time,
                          'Time',
                          classroom.formattedTime,
                        ),
                        _buildClassroomDetail(
                          Icons.timer,
                          'Duration',
                          classroom.formattedDuration,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Already Purchased Warning
                if (hasPurchased) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, 
                                   color: Colors.green, 
                                   size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Already Purchased',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'You have already booked this class. ${classroom.isLive ? "You can join now!" : "You'll receive a notification when class starts."}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (classroom.isLive)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isJoining ? null : _joinLiveClass,
                        icon: _isJoining
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.video_call),
                        label: Text(_isJoining ? 'Joining...' : 'Join Live Class'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                      ),
                    ),
                ] else ...[
                  // Payment Details
                  const Text(
                    'Payment Details',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Class Fee:',
                                  style: TextStyle(fontSize: 16)),
                              Text(
                                classroom.formattedPrice,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Amount:',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  )),
                              Text(
                                classroom.formattedPrice,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Notes Input
                  const Text(
                    'Additional Notes (Optional)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          icon: Icon(Icons.note, color: AppColors.primary),
                          border: InputBorder.none,
                          hintText: 'Any special requirements or questions...',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Terms and Conditions
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: CheckboxListTile(
                      value: _agreedToTerms,
                      onChanged: (value) {
                        setState(() {
                          _agreedToTerms = value ?? false;
                        });
                      },
                      activeColor: AppColors.primary,
                      title: const Text(
                        'I agree to the terms and conditions',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: const Text(
                        'Payment is non-refundable once class starts',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Pay Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isPurchasing ? null : _submitBooking,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      icon: _isPurchasing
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
                          : const Icon(Icons.payment),
                      label: Text(
                        _isPurchasing 
                            ? 'Processing...' 
                            : 'Pay ${classroom.formattedPrice}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Secure Payment Badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.security, 
                           size: 16, 
                           color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        'Secure payment via Razorpay',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClassroomDetail(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}