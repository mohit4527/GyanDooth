import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/SuperBoard/superboard_module.dart';
import 'package:gyan_dooth/models/freelanceclassroom_model.dart';
import 'package:gyan_dooth/screens/student/booking_form_screen.dart';
import 'package:gyan_dooth/services/freelance_api_services.dart';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:gyan_dooth/theme/app_theme.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:gyan_dooth/models/teacher_model.dart' as api_models;

class FreelanceClassroomCard extends ConsumerStatefulWidget {
  final FreelanceClassroom classroom;

  const FreelanceClassroomCard({super.key, required this.classroom});

  @override
  ConsumerState<FreelanceClassroomCard> createState() =>
      _FreelanceClassroomCardState();
}

class _FreelanceClassroomCardState
    extends ConsumerState<FreelanceClassroomCard> {
  late Razorpay _razorpay;
  bool _isPurchasing = false;
  bool _isJoining = false;
  String? _currentStudentId;
  String? _currentOrderId;
  String _formatDateTime(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final date = "${dt.day} ${months[dt.month - 1]} ${dt.year}";
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final period = dt.hour >= 12 ? "PM" : "AM";
    final time = "$hour:${dt.minute.toString().padLeft(2, '0')} $period";

    return "$date $time";
  }

  @override
  void initState() {
    super.initState();
    _initRazorpay();
    _loadStudentId();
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
        _showToast('🎉 Payment verified! You can now join the class.');

        // Refresh the classroom list
        // ref.read(freelanceClassroomProvider.notifier).refresh();

        // Auto-navigate to join if live
        if (widget.classroom.isLive) {
          await Future.delayed(const Duration(seconds: 1));
          _joinLiveClassWithAgora();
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

  // Purchase classroom
  Future<void> _purchaseClassroom() async {
    if (_currentStudentId == null) {
      _showToast('❌ Please login first');
      return;
    }

    setState(() => _isPurchasing = true);

    try {
      // Create order
      final orderData = await FreelanceClassroomService.purchaseClassroom(
        sessionId: widget.classroom.id,
        studentId: _currentStudentId!,
      );

      if (orderData['success'] == true && orderData['order'] != null) {
        final order = orderData['order'];
        _currentOrderId = order['id'];

        // Open Razorpay checkout
        var options = {
          'key': 'rzp_live_Ri2xw3RMtdRDu0', // Your Razorpay key
          'amount': order['amount'],
          'currency': order['currency'],
          'name': 'GyanDoot',
          'description': widget.classroom.title,
          'order_id': order['id'],
          'prefill': {
            'contact': await SessionManager.getUserPhone() ?? '',
            'email': '',
          },
          'theme': {'color': '#E11D48'},
        };

        _razorpay.open(options);
      } else {
        throw Exception('Failed to create order');
      }
    } catch (e) {
      print('❌ Purchase error: $e');
      _showToast('❌ Purchase failed: $e');
      setState(() => _isPurchasing = false);
    }
  }

  // 🎥 Join live class with Agora - FIXED VERSION
  Future<void> _joinLiveClassWithAgora() async {
    if (_isJoining) return;

    setState(() => _isJoining = true);

    try {
      _showToast('🔄 Getting class details...');

      final token = await SessionManager.getUserToken();
      if (token == null || token.isEmpty) {
        throw Exception('User not logged in');
      }

      final response = await http.post(
        Uri.parse(
          'https://tourpicker.sohail.codes/api/freelance-classroom/join-live',
        ),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'token': token, 'sessionId': widget.classroom.id}),
      );

      print('📡 Join Response Status: ${response.statusCode}');
      print('📡 Join Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          final channelName = data['channelName'] as String?;
          final agoraToken = data['token'] as String?;

          // CRITICAL: Validate channel name
          if (channelName == null || channelName.isEmpty) {
            throw Exception('Invalid channel name from API');
          }

          print('✅ === JOIN INFO ===');
          print('📋 Channel: $channelName');
          print(
            '🔑 Token: ${agoraToken != null ? "Received" : "Not received"}',
          );
          print('🎓 Joining as: Student');
          print('===================');

          _showToast('🎥 Joining live class...');

          if (!mounted) return;

          // Navigate with the channel name from API
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MainSessionPage(
                role: UserRole.student,
                joinRoomId: channelName, // MUST use exact channel from API
              ),
            ),
          );

          _showToast('👋 Left the class');
        } else {
          throw Exception(data['message'] ?? 'Failed to join class');
        }
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to join');
      }
    } catch (e) {
      print('❌ Join error: $e');
      String userMessage =
          '❌ Join failed: ${e.toString().replaceAll('Exception: ', '')}';
      _showToast(userMessage);
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  // Show success dialog with channel info
  void _showSuccessDialog(String channelName, String? agoraToken) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 12),
            Text('Ready to Join!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You can now join the live class:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Channel: $channelName'),
                  if (agoraToken != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Token: ${agoraToken.substring(0, 20)}...',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Uncomment the MainSessionPage navigation in the code to join.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final classroom = widget.classroom;
    final hasPurchased =
        _currentStudentId != null && classroom.hasPurchased(_currentStudentId!);

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with status badge
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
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
                      const SizedBox(height: 4),
                      if (classroom.teacher != null)
                        Text(
                          'by ${classroom.teacher!.name}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),
                ),
                _buildStatusBadge(classroom.status),
              ],
            ),
          ),

          // Details section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  classroom.description,
                  style: const TextStyle(fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),

                // Class details
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _buildInfoChip(Icons.school, classroom.classInfo.name),
                    _buildInfoChip(Icons.subject, classroom.subject),
                    _buildInfoChip(Icons.language, classroom.medium),
                    _buildInfoChip(Icons.menu_book, classroom.board.name),
                  ],
                ),

                const SizedBox(height: 12),

                // Time and date
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 12, color: Colors.orange),
                    const SizedBox(width: 6),
                    Text(
                      "${_formatDateTime(classroom.startTime)}  _  ${_formatDateTime(classroom.endTime)}",
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Price and action buttons
                Row(
                  children: [
                    Text(
                      classroom.formattedPrice,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),

                    // Action buttons based on status
                    if (classroom.isLive && hasPurchased) ...[
                      ElevatedButton.icon(
                        onPressed: _isJoining ? null : _joinLiveClassWithAgora,
                        icon: _isJoining
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.video_call),
                        label: Text(_isJoining ? 'Joining...' : 'Join Live'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ] else if (classroom.isLive && !hasPurchased) ...[
                      ElevatedButton.icon(
                        onPressed: _isPurchasing ? null : _purchaseClassroom,
                        icon: _isPurchasing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.shopping_cart),
                        label: Text(
                          _isPurchasing ? 'Processing...' : 'Buy & Join',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ] else if (classroom.isUpcoming) ...[
                      if (hasPurchased)
                        const Chip(
                          label: Text('Purchased ✓'),
                          backgroundColor: Color(0xFFE8F5E9),
                          avatar: Icon(Icons.check_circle, color: Colors.green),
                          padding: EdgeInsets.symmetric(horizontal: 12),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: _isPurchasing ? null : _purchaseClassroom,
                          icon: _isPurchasing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.shopping_cart),
                          label: Text(
                            _isPurchasing ? 'Processing...' : 'Buy Now',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                    ] else if (classroom.isCompleted) ...[
                      const Chip(
                        label: Text('Completed'),
                        backgroundColor: Colors.grey,
                        avatar: Icon(Icons.done, color: Colors.white),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    IconData icon;

    switch (status) {
      case 'Ongoing':
        color = Colors.green;
        icon = Icons.circle;
        break;
      case 'Upcoming':
        color = Colors.orange;
        icon = Icons.schedule;
        break;
      case 'Completed':
        color = Colors.grey;
        icon = Icons.check_circle;
        break;
      default:
        color = Colors.blue;
        icon = Icons.info;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 4),
          Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Chip(
      avatar: Icon(icon, size: 16, color: AppColors.primary),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: AppColors.primaryLight.withOpacity(0.1),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

// 🆕 NEW: Freelance Teacher Card for Home Screen
// Add this to your freelanceclassroomcardwidget.dart file

// 🆕 UPDATED: Freelance Teacher Card for Home Screen with Bottom Sheet
// Add this to your freelanceclassroomcardwidget.dart file

// 🆕 UPDATED: Freelance Teacher Card for Home Screen with Bottom Sheet
class FreelanceTeacherCarda extends StatelessWidget {
  final FreelanceClassroom classroom;

  const FreelanceTeacherCarda({super.key, required this.classroom});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.accentLight,
              child: Icon(
                classroom.isLive ? Icons.video_call : Icons.schedule,
                color: AppColors.primary,
              ),
            ),
            if (classroom.isLive)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          "${classroom.title} • ${classroom.teacher?.name ?? 'Teacher'}",
          style: const TextStyle(fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("${classroom.subject} • ${classroom.formattedPrice}"),
            Text("${classroom.board.name} • ${classroom.medium}"),
            Row(
              children: [
                if (classroom.isLive) ...[
                  const Icon(Icons.circle, size: 8, color: Colors.green),
                  const SizedBox(width: 4),
                  const Text(
                    "LIVE NOW",
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ] else ...[
                  const Icon(Icons.schedule, size: 12, color: Colors.orange),
                  const SizedBox(width: 4),
                  Text(
                    classroom.formattedTime,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ],
            ),
          ],
        ),

        trailing: ElevatedButton(
          onPressed: () {
            // Show bottom sheet with classroom details
            _showFreelanceClassroomDetails(context, classroom);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text("View"),
        ),
      ),
    );
  }

  void _showFreelanceClassroomDetails(
    BuildContext context,
    FreelanceClassroom classroom,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) =>
          FreelanceClassroomDetailsSheet(classroom: classroom),
    );
  }
}

// 🆕 NEW: Bottom Sheet for Freelance Classroom Details
// 🆕 UPDATED: Bottom Sheet with Separate Start/End Date & Time
class FreelanceClassroomDetailsSheet extends ConsumerStatefulWidget {
  final FreelanceClassroom classroom;

  const FreelanceClassroomDetailsSheet({super.key, required this.classroom});

  @override
  ConsumerState<FreelanceClassroomDetailsSheet> createState() =>
      _FreelanceClassroomDetailsSheetState();
}

class _FreelanceClassroomDetailsSheetState
    extends ConsumerState<FreelanceClassroomDetailsSheet> {
  final bool _isPurchasing = false;
  String? _currentStudentId;

  @override
  void initState() {
    super.initState();
    _loadStudentId();
  }

  Future<void> _loadStudentId() async {
    final userId = await SessionManager.getUserId();
    if (mounted) {
      setState(() {
        _currentStudentId = userId;
      });
    }
  }

  // Helper to format date
  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // Helper to format time
  String _formatTime(DateTime time) {
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:${time.minute.toString().padLeft(2, '0')} $period';
  }

  @override
  Widget build(BuildContext context) {
    final classroom = widget.classroom;
    final hasPurchased =
        _currentStudentId != null && classroom.hasPurchased(_currentStudentId!);

    return Container(
      padding: const EdgeInsets.all(20),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with close button
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.accentLight,
                  child: Text(
                    classroom.teacher?.name.isNotEmpty == true
                        ? classroom.teacher!.name[0].toUpperCase()
                        : 'T',
                    style: const TextStyle(
                      color: AppColors.primary,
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
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "by ${classroom.teacher?.name ?? 'Teacher'}",
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Status Badge
            _buildStatusBadge(classroom.status),

            const SizedBox(height: 16),

            // Description
            const Text(
              "Description",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              classroom.description,
              style: const TextStyle(color: AppColors.textSecondary),
            ),

            const SizedBox(height: 20),

            // Class Details
            const Text(
              "Class Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildDetailRow("Subject", classroom.subject),
            _buildDetailRow("Class", classroom.classInfo.name),
            _buildDetailRow("Board", classroom.board.name),
            _buildDetailRow("Medium", classroom.medium),

            const SizedBox(height: 16),

            // 🆕 START DATE & TIME SECTION
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.play_circle, color: Colors.green, size: 20),
                      SizedBox(width: 8),
                      Text(
                        "Start Details",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildDetailRow(
                    "Start Date",
                    _formatDate(classroom.startTime),
                  ),
                  _buildDetailRow(
                    "Start Time",
                    _formatTime(classroom.startTime),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 🆕 END DATE & TIME SECTION
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.stop_circle, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text(
                        "End Details",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildDetailRow("End Date", _formatDate(classroom.endTime)),
                  _buildDetailRow("End Time", _formatTime(classroom.endTime)),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _buildDetailRow("Duration", classroom.formattedDuration),
            _buildDetailRow("Price", classroom.formattedPrice),

            const SizedBox(height: 20),

            // Purchase Status
            if (hasPurchased) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "You have already purchased this class",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      // Navigate to freelance booking form
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              FreelanceBookingFormScreen(classroom: classroom),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(hasPurchased ? "View Booking" : "Book Now"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Messaging feature coming soon!'),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text("Message"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    IconData icon;

    switch (status) {
      case 'Ongoing':
        color = Colors.green;
        icon = Icons.circle;
        break;
      case 'Upcoming':
        color = Colors.orange;
        icon = Icons.schedule;
        break;
      case 'Completed':
        color = Colors.grey;
        icon = Icons.check_circle;
        break;
      default:
        color = Colors.blue;
        icon = Icons.info;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 4),
          Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              "$label:",
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class FreelanceClassroomConverter {
  /// Convert FreelanceClassroom to Teacher model for booking
  static api_models.Teacher toTeacher(FreelanceClassroom classroom) {
    return api_models.Teacher(
      id: classroom.teacher?.id ?? classroom.id,
      name: classroom.teacher?.name ?? 'Teacher',

      exp: 5, // Default experience value
      fee: classroom.price,
      subjects: [classroom.subject],
      classes: [classroom.classInfo.name],
      board: api_models.Board(
        id: classroom.board.id,
        name: classroom.board.name,
      ),
      medium: classroom.medium,
      mode: ['online'], // Freelance classes are online
      demoPrice: 0, // Default to free demo
    );
  }
}
