import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/booked_teachers_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/session_manager.dart';
import '../../services/feedback_service.dart';
import '../../services/payment_service.dart';
import '../../theme/app_theme.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

/// 📊 Student Teacher Detail Screen (Read-Only)
/// Shows detailed attendance, fee status for a specific teacher
/// Similar to teacher panel but read-only for students
class StudentTeacherDetailScreen extends ConsumerStatefulWidget {
  final BookedTeacher teacher;

  const StudentTeacherDetailScreen({super.key, required this.teacher});

  @override
  ConsumerState<StudentTeacherDetailScreen> createState() =>
      _StudentTeacherDetailScreenState();
}

class _StudentTeacherDetailScreenState
    extends ConsumerState<StudentTeacherDetailScreen> {
  Map<String, dynamic>? attendanceData;
  bool isLoadingAttendance = true;
  Timer? _refreshTimer;
  String? studentId;

  // 📅 Attendance Map: DateTime -> bool (true=present, false=absent, null=unmarked)
  Map<DateTime, bool?> attendanceMap = {};
  String? extractedBookingId;

  // Payment
  late Razorpay _razorpay;
  bool isProcessingPayment = false;

  // Feedback
  final TextEditingController _feedbackController = TextEditingController();

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _feedbackController.dispose();
    _razorpay.clear();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _initializeData();
    _initializeRazorpay();
    _setupAutoRefresh();
  }

  Future<void> _initializeData() async {
    studentId = await SessionManager.getUserId();
    _fetchAttendance();
  }

  void _setupAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _fetchAttendance();
      }
    });
  }

  void _initializeRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  Future<void> _fetchAttendance() async {
    if (studentId == null) return;

    try {
      setState(() => isLoadingAttendance = true);

      final response = await AttendanceService.getStudentAttendance(studentId!);

      if (mounted) {
        setState(() {
          attendanceData = response;
          _populateAttendanceMap();
          isLoadingAttendance = false;
        });
      }
    } catch (e) {
      print('❌ Error fetching attendance: $e');
      if (mounted) {
        setState(() => isLoadingAttendance = false);
      }
    }
  }

  void _populateAttendanceMap() {
    attendanceMap.clear();

    if (attendanceData == null) {
      print('⚠️ No attendance data to populate');
      return;
    }

    print('🔍 [Student] Populating attendance map from data...');

    // Check if we have attendanceByBooking structure
    if (attendanceData!['attendanceByBooking'] != null) {
      final attendanceByBooking =
          attendanceData!['attendanceByBooking'] as Map<String, dynamic>;
      print('📚 Found ${attendanceByBooking.length} booking(s)');

      // Extract booking ID from response
      if (attendanceByBooking.isNotEmpty) {
        extractedBookingId = attendanceByBooking.keys.first;
        print('✅ BOOKING ID EXTRACTED: $extractedBookingId');
      }

      // Iterate through each booking
      attendanceByBooking.forEach((bookingId, records) {
        print('📖 Processing booking: $bookingId');

        // Binary string format {"2025-12": "1000000..."}
        if (records is Map<String, dynamic>) {
          print('   ✅ Found month-based binary format');
          records.forEach((monthKey, binaryString) {
            print('   📅 Month: $monthKey, Binary: $binaryString');

            if (binaryString is String && monthKey.contains('-')) {
              // Parse month: "2025-12"
              final parts = monthKey.split('-');
              if (parts.length == 2) {
                final year = int.tryParse(parts[0]);
                final month = int.tryParse(parts[1]);

                if (year != null && month != null) {
                  // Parse binary string: each character = 1 day
                  // '1' = Present (green), '0' = Absent (red)
                  for (int day = 0; day < binaryString.length; day++) {
                    final char = binaryString[day];
                    final date = DateTime(year, month, day + 1);

                    if (char == '1') {
                      attendanceMap[date] = true;
                      print('      ✓ Day ${day + 1}: Present');
                    } else if (char == '0') {
                      attendanceMap[date] = false;
                      print('      ✗ Day ${day + 1}: Absent');
                    }
                  }
                }
              }
            }
          });
        }
      });
    }

    print('✅ Attendance map populated with ${attendanceMap.length} records');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.teacher.teacherName ?? 'Teacher Details'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchAttendance,
          ),
        ],
      ),
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: isLoadingAttendance && attendanceData == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Teacher Info Card
                    _buildTeacherInfoCard(theme),
                    const SizedBox(height: 20),

                    // Real-time Sync Indicator
                    _buildSyncIndicator(),
                    const SizedBox(height: 20),

                    // Attendance Card
                    _buildAttendanceCard(theme),
                    const SizedBox(height: 20),

                    // Fee Status Card
                    _buildFeeStatusCard(theme),
                    const SizedBox(height: 20),

                    // Feedback Card
                    _buildFeedbackCard(theme),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildTeacherInfoCard(ThemeData theme) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              radius: 32,
              child: Text(
                widget.teacher.teacherName != null &&
                        widget.teacher.teacherName!.isNotEmpty
                    ? widget.teacher.teacherName![0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.teacher.teacherName ?? 'Unknown Teacher',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID: ${widget.teacher.teacherId}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.teacher.bookingType == 'demo'
                              ? 'Demo Class'
                              : 'Full Course',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (widget.teacher.fee != null)
                        Text(
                          '₹${widget.teacher.fee}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncIndicator() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.sync, color: Colors.green, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '🔄 Auto-syncing every 30 seconds with teacher updates',
              style: TextStyle(fontSize: 12, color: Colors.green[700]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard(ThemeData theme) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_month, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Monthly Attendance',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (attendanceMap.isNotEmpty) ...[
              _buildAttendanceStats(),
              const SizedBox(height: 16),
              _buildAttendanceCalendar(theme),
            ] else
              _buildNoAttendanceWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceStats() {
    final presentCount = attendanceMap.values.where((v) => v == true).length;
    final absentCount = attendanceMap.values.where((v) => v == false).length;
    final totalDays = presentCount + absentCount;
    final percentage = totalDays > 0
        ? ((presentCount / totalDays) * 100).toStringAsFixed(1)
        : '0.0';

    return Row(
      children: [
        Expanded(
          child: _buildStatBox(
            'Total',
            totalDays.toString(),
            Colors.blue.shade100,
            Colors.blue.shade700,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatBox(
            'Present',
            presentCount.toString(),
            Colors.green.shade100,
            Colors.green.shade700,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatBox(
            'Absent',
            absentCount.toString(),
            Colors.red.shade100,
            Colors.red.shade700,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatBox(
            'Rate',
            '$percentage%',
            Colors.purple.shade100,
            Colors.purple.shade700,
          ),
        ),
      ],
    );
  }

  Widget _buildStatBox(String label, String value, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, color: textColor)),
        ],
      ),
    );
  }

  Widget _buildAttendanceCalendar(ThemeData theme) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final firstWeekday = currentMonth.weekday % 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              DateFormat('MMMM yyyy').format(now),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.visibility, size: 14, color: Colors.blue),
                  SizedBox(width: 4),
                  Text(
                    'Read Only',
                    style: TextStyle(fontSize: 11, color: Colors.blue.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Weekday headers
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: 7,
          itemBuilder: (context, index) {
            final weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
            return Center(
              child: Text(
                weekdays[index],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        // Calendar days
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemCount: firstWeekday + daysInMonth,
          itemBuilder: (context, index) {
            if (index < firstWeekday) {
              return const SizedBox.shrink();
            }

            final day = index - firstWeekday + 1;
            final date = DateTime(now.year, now.month, day);
            final attendance = attendanceMap[date];

            return _buildCalendarDay(date, attendance, theme);
          },
        ),
        const SizedBox(height: 16),
        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLegendItem(Icons.check_circle, Colors.green, 'Present'),
            const SizedBox(width: 16),
            _buildLegendItem(Icons.cancel, Colors.red, 'Absent'),
            const SizedBox(width: 16),
            _buildLegendItem(Icons.circle_outlined, Colors.grey, 'Unmarked'),
          ],
        ),
      ],
    );
  }

  Widget _buildCalendarDay(DateTime date, bool? attendance, ThemeData theme) {
    final isToday =
        DateFormat('yyyy-MM-dd').format(date) ==
        DateFormat('yyyy-MM-dd').format(DateTime.now());

    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData? icon;

    if (attendance == null) {
      // Unmarked
      bgColor = Colors.grey.shade50;
      borderColor = Colors.grey.shade300;
      textColor = Colors.grey.shade600;
      icon = null;
    } else if (attendance) {
      // Present
      bgColor = Colors.green.shade50;
      borderColor = Colors.green.shade300;
      textColor = Colors.green.shade700;
      icon = Icons.check;
    } else {
      // Absent
      bgColor = Colors.red.shade50;
      borderColor = Colors.red.shade300;
      textColor = Colors.red.shade700;
      icon = Icons.close;
    }

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isToday ? theme.colorScheme.primary : borderColor,
          width: isToday ? 2 : 1,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                color: textColor,
              ),
            ),
            if (icon != null) Icon(icon, size: 12, color: textColor),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(IconData icon, Color color, String label) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[700])),
      ],
    );
  }

  Widget _buildNoAttendanceWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.event_busy, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 8),
            Text(
              'No attendance data available',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Text(
              'Teacher will mark your attendance',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeeStatusCard(ThemeData theme) {
    final isPaid =
        widget.teacher.paymentStatus == 'completed' ||
        widget.teacher.paymentStatus == 'paid';

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.payment, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Fee Status',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Fee details
            _buildFeeRow('Monthly Fee', '₹${widget.teacher.fee ?? 0}'),
            const Divider(),
            _buildFeeRow(
              'Platform Fee (10%)',
              '₹${((widget.teacher.fee ?? 0) * 0.1).toStringAsFixed(0)}',
            ),
            const Divider(thickness: 2),
            _buildFeeRow(
              'Total Amount',
              '₹${((widget.teacher.fee ?? 0) * 1.1).toStringAsFixed(0)}',
              isBold: true,
            ),
            const SizedBox(height: 16),

            // Payment Status
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isPaid ? Colors.green.shade100 : Colors.orange.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    isPaid ? Icons.check_circle : Icons.pending,
                    color: isPaid ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isPaid ? 'Payment Completed ✅' : 'Payment Pending 💳',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isPaid ? Colors.green[700] : Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (!isPaid) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isProcessingPayment ? null : _showPaymentPopup,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: isProcessingPayment
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text(
                          '💳 Pay Now',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeeRow(String label, String amount, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 16 : 14,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              fontSize: isBold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(ThemeData theme) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.feedback, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Send Feedback to Teacher',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _feedbackController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Write your feedback here...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitFeedback,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Submit Feedback'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('💳 Payment Confirmation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Teacher: ${widget.teacher.teacherName}'),
            const SizedBox(height: 8),
            Text(
              'Amount: ₹${((widget.teacher.fee ?? 0) * 1.1).toStringAsFixed(0)}',
            ),
            const SizedBox(height: 8),
            const Text(
              'Proceed with payment?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _processPayment();
            },
            child: const Text('Pay Now'),
          ),
        ],
      ),
    );
  }

  void _processPayment() async {
    setState(() => isProcessingPayment = true);

    try {
      final orderResponse = await PaymentService.createTeacherFeeOrder(
        teacherId: widget.teacher.teacherId ?? '',
        amount: ((widget.teacher.fee ?? 0) * 1.1).toDouble(),
      );

      final options = {
        'key': 'rzp_test_yourkey', // Replace with actual key
        'amount': orderResponse['amount'],
        'currency': orderResponse['currency'],
        'name': 'Gyan Dooth',
        'description': 'Teacher Fee Payment',
        'order_id': orderResponse['id'],
        'prefill': {
          'contact': await SessionManager.getUserPhone() ?? '',
          'email':
              '${await SessionManager.getUserName() ?? 'student'}@gyandooth.com',
        },
      };

      _razorpay.open(options);
    } catch (e) {
      setState(() => isProcessingPayment = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Payment failed: $e')));
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    setState(() => isProcessingPayment = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🎉 Payment Successful!'),
        backgroundColor: Colors.green,
      ),
    );
    // Refresh teacher status
    ref.read(bookedTeachersProvider.notifier).fetchBookedTeachers();
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    setState(() => isProcessingPayment = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ Payment Failed: ${response.message}'),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    setState(() => isProcessingPayment = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('External wallet not supported')),
    );
  }

  Future<void> _submitFeedback() async {
    final text = _feedbackController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter feedback')));
      return;
    }

    try {
      await FeedbackService.sendStudentFeedback(feedback: text);

      _feedbackController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Feedback submitted!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to submit: $e')));
    }
  }
}
