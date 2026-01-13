import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/student_analytics_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/session_manager.dart';
import '../../services/attendance_test_service.dart';
import '../../services/feedback_service.dart';
import '../../services/payment_service.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class StudentTrackRecordScreen extends ConsumerStatefulWidget {
  final String teacherId;
  final String teacherName;
  final String? studentId; // Add studentId parameter for shared data

  const StudentTrackRecordScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
    this.studentId, // Optional for now, will get from session
  });

  @override
  ConsumerState<StudentTrackRecordScreen> createState() =>
      _StudentTrackRecordScreenState();
}

class _StudentTrackRecordScreenState
    extends ConsumerState<StudentTrackRecordScreen> {
  String feedbackText = '';
  final TextEditingController _feedbackController = TextEditingController();
  String get studentId =>
      widget.studentId ??
      '690c8c79338800e171b7dda9'; // Default student ID for now

  // 🔥 Attendance state
  Map<String, dynamic>? attendanceData;
  bool isLoadingAttendance = true;
  Timer? _refreshTimer;

  // Payment related fields
  late Razorpay _razorpay;
  bool isProcessingPayment = false;
  String? currentOrderId;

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
    _fetchStudentAttendance();
    _initializeRazorpay();

    // Set up periodic refresh to catch teacher updates
    _setupAutoRefresh();
  }

  // 🔄 Setup automatic refresh to catch teacher updates
  void _setupAutoRefresh() {
    _refreshTimer?.cancel(); // Cancel existing timer

    // Refresh every 30 seconds to catch teacher updates
    _refreshTimer = Timer.periodic(Duration(seconds: 30), (timer) {
      if (mounted) {
        print('🔄 DEBUG: Auto-refreshing attendance data...');
        _fetchStudentAttendance();
      } else {
        timer.cancel();
      }
    });

    print('🔄 DEBUG: Auto-refresh timer setup complete');
  }

  // 🧪 Test attendance API
  Future<void> _testAttendanceAPI() async {
    print('🧪 DEBUG: Testing attendance API...');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🧪 Testing attendance API... Check console'),
        backgroundColor: Colors.purple,
      ),
    );

    await AttendanceTestService.testStudentAttendanceAPI();

    // Also test the curl student ID
    final curlResult = await AttendanceTestService.testCurlStudentId();

    if (curlResult != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ API test successful! Found working data.'),
          backgroundColor: Colors.green,
        ),
      );

      // Update with working data if available
      setState(() {
        attendanceData = curlResult;
        isLoadingAttendance = false;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ API test failed. Check console logs.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // 🔥 Fetch student attendance from API with proper studentId
  Future<void> _fetchStudentAttendance() async {
    // Get real student ID from session
    String? realStudentId;
    try {
      realStudentId = await SessionManager.getUserId();
      print('📊 DEBUG: Real studentId from session: $realStudentId');
    } catch (e) {
      print('⚠️ DEBUG: Could not get student ID from session: $e');
    }

    // Use real student ID if available, otherwise use the default
    final useStudentId = realStudentId ?? studentId;
    print(
      '📊 DEBUG: _fetchStudentAttendance called for studentId: $useStudentId',
    );

    try {
      setState(() {
        isLoadingAttendance = true;
      });

      final response = await AttendanceService.getStudentAttendance(
        useStudentId,
      );
      print('✅ DEBUG: Attendance data fetched: $response');

      setState(() {
        attendanceData = response;
        isLoadingAttendance = false;
      });

      // Show success message
      if (mounted && attendanceData != null) {
        final recordCount =
            (attendanceData!['attendance'] as List?)?.length ?? 0;
        print('📊 DEBUG: Loaded $recordCount attendance records');
      }
    } catch (e) {
      print('❌ DEBUG: Error fetching attendance: $e');
      setState(() {
        isLoadingAttendance = false;
      });

      // Show error snackbar with retry option
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '📊 Failed to load attendance: ${e.toString().replaceAll("Exception: ", "")}',
            ),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _fetchStudentAttendance,
            ),
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  // Mock data - replace with actual API calls
  final List<SyllabusItem> syllabusProgress = [
    SyllabusItem(
      title: 'Algebra - Quadratic Equations',
      status: SyllabusStatus.pending,
    ),
    SyllabusItem(
      title: 'Linear Equations in Two Variables',
      status: SyllabusStatus.completed,
    ),
    SyllabusItem(
      title: 'Arithmetic Progressions',
      status: SyllabusStatus.completed,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(studentAnalyticsProvider(studentId));

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.pink.shade400, Colors.orange.shade300],
          ),
        ),
        child: SafeArea(
          child: analyticsState.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : analyticsState.error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, color: Colors.white, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Error: ${analyticsState.error}',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () =>
                            ref.refresh(studentAnalyticsProvider(studentId)),
                        child: Text('Retry'),
                      ),
                    ],
                  ),
                )
              : analyticsState.data == null
              ? const Center(
                  child: Text(
                    'No data available',
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back button and header
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),

                      // Teacher info card
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Teacher: ${widget.teacherName}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Offline tuition booked via app',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                '33% done',
                                style: TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Main content cards - Single column layout
                      Column(
                        children: [
                          // Attendance Card - First priority
                          _buildAttendanceCard(),
                          const SizedBox(height: 20),

                          // Payment Card - Second priority
                          _buildPaymentCard(),
                          const SizedBox(height: 20),

                          // Feedback Card - Last
                          _buildFeedbackCard(),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildAttendanceCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.blue.shade50, Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.calendar_today,
                    color: Colors.blue.shade600,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Attendance Record',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (!isLoadingAttendance)
                  IconButton(
                    onPressed: _fetchStudentAttendance,
                    icon: const Icon(
                      Icons.refresh,
                      color: Colors.blue,
                      size: 16,
                    ),
                    tooltip: 'Refresh',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                if (!isLoadingAttendance)
                  IconButton(
                    onPressed: _testAttendanceAPI,
                    icon: const Icon(
                      Icons.science,
                      color: Colors.purple,
                      size: 16,
                    ),
                    tooltip: 'Test API',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                if (isLoadingAttendance)
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // 🔥 Real API Data Display
            if (isLoadingAttendance)
              Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text(
                      'Loading attendance...',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              )
            else if (attendanceData == null)
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Failed to load attendance data',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              )
            else
              _buildAttendanceDataWidget(),

            const SizedBox(height: 12),
            // Real-time update status for students
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.sync, color: Colors.green, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '🔄 Real-time sync: Updates when teacher marks attendance',
                      style: TextStyle(fontSize: 11, color: Colors.green[700]),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔥 Build real attendance data widget
  Widget _buildAttendanceDataWidget() {
    if (attendanceData == null) return Container();

    print('📊 DEBUG: Building attendance widget with data: $attendanceData');

    // Extract attendance records from API response
    final List<dynamic> records = attendanceData!['attendance'] ?? [];
    final stats = attendanceData!['stats'] ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Summary stats
        if (stats.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Total',
                '${stats['totalDays'] ?? 0}',
                Colors.blue,
              ),
              _buildStatItem(
                'Present',
                '${stats['presentDays'] ?? 0}',
                Colors.green,
              ),
              _buildStatItem(
                'Absent',
                '${stats['absentDays'] ?? 0}',
                Colors.red,
              ),
              _buildStatItem(
                'Rate',
                '${(stats['attendanceRate'] ?? 0).toStringAsFixed(1)}%',
                Colors.orange,
              ),
            ],
          ),
          SizedBox(height: 16),
        ],

        // Recent attendance records
        if (records.isNotEmpty) ...[
          Text(
            'Recent Records:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8),
          ...records
              .take(5)
              .map((record) => _buildAttendanceRecordItem(record)),
        ] else ...[
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today, color: Colors.grey, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No attendance records found',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // 🔥 Build stat item
  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
      ],
    );
  }

  // 🔥 Build attendance record item
  Widget _buildAttendanceRecordItem(Map<String, dynamic> record) {
    final date = record['date'] ?? 'Unknown';
    final present = record['present'] ?? false;
    final remarks = record['remarks'];

    return Container(
      margin: EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            flex: 2,
            child: Text(
              date.toString().split('T')[0], // Remove time part
              style: TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ),
          Flexible(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: present ? Colors.green.shade100 : Colors.red.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                present ? 'Present' : 'Absent',
                style: TextStyle(
                  color: present ? Colors.green[700] : Colors.red[700],
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (remarks != null) Icon(Icons.note, size: 12, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildPaymentCard() {
    final bool hasPaid = DateTime.now().day % 2 == 0; // Mock payment status

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.orange.shade50, Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.payment,
                    color: Colors.orange.shade600,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Payments',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nov 2025',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '₹2000 + 10% fee',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                if (!hasPaid)
                  Flexible(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: isProcessingPayment ? null : _showPaymentPopup,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isProcessingPayment
                            ? Colors.grey
                            : Colors.orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      child: isProcessingPayment
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text('Pay', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                if (hasPaid)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '✓ Paid',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.green.shade50, Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.feedback,
                    color: Colors.green.shade600,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Feedback to Admin',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _feedbackController,
              onChanged: (value) => feedbackText = value,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Share issues or suggestions',
                hintStyle: TextStyle(color: Colors.grey.shade400),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.orange),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitFeedback,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  'Send',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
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
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [Colors.blue.shade50, Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Payment icon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.payment,
                    color: Colors.blue.shade600,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  'Payment Required',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade700,
                  ),
                ),
                const SizedBox(height: 12),

                // Payment details
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Teacher Fee:',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                          const Text(
                            '₹2000',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Platform Fee (10%):',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                          const Text(
                            '₹200',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const Divider(),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Amount:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '₹2200',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Payment buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: isProcessingPayment
                            ? null
                            : () {
                                Navigator.of(context).pop();
                                _processPayment();
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isProcessingPayment
                              ? Colors.grey
                              : Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isProcessingPayment
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Processing...'),
                                ],
                              )
                            : const Text(
                                '💳 Pay Now',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _processPayment() async {
    setState(() {
      isProcessingPayment = true;
    });

    try {
      // Create payment order for teacher fee
      final orderResponse = await _createTeacherFeeOrder();
      currentOrderId = orderResponse['order']['id'];

      if (currentOrderId == null) {
        throw Exception('Failed to get order ID from payment service');
      }

      setState(() {
        isProcessingPayment = false;
      });

      // Open Razorpay payment
      var options = {
        'key': PaymentService
            .razorpayLiveKey, // Live Razorpay key for admin payments
        'amount': orderResponse['order']['amount'], // Amount in paise
        'name': 'GyanDoot - Teacher Fee',
        'order_id': currentOrderId,
        'description': 'Monthly Teacher Fee Payment',
        'timeout': 300, // 5 minutes
        'prefill': {
          'contact': await _getUserPhone(),
          'email': await _getUserEmail(),
        },
        'theme': {'color': '#991B1B'},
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
        isProcessingPayment = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Payment Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _submitFeedback() async {
    print('🔥 DEBUG: Student _submitFeedback() called');
    print('🔥 DEBUG: feedbackText length: ${feedbackText.length}');
    print('🔥 DEBUG: feedbackText content: "$feedbackText"');

    if (feedbackText.trim().isEmpty) {
      print('❌ DEBUG: Feedback text is empty');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your feedback')),
      );
      return;
    }

    print('🔥 DEBUG: Showing loading dialog...');
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      print('🔥 DEBUG: About to call FeedbackService.sendStudentFeedback()');
      print('🔥 DEBUG: Trimmed feedback: "${feedbackText.trim()}"');

      // 🔧 Debug service configuration first
      FeedbackService.debugServiceInfo();

      // 🔥 Use real FeedbackService to send student feedback
      final response = await FeedbackService.sendStudentFeedback(
        feedback: feedbackText.trim(),
      );

      print('🔥 DEBUG: Got response from FeedbackService');
      print('🔥 DEBUG: Response type: ${response.runtimeType}');
      print('🔥 DEBUG: Response content: $response');

      // Clear feedback text immediately (this works even if widget unmounted)
      _feedbackController.clear();
      feedbackText = '';
      print('🔥 DEBUG: Cleared feedback text and controller');

      // Always close loading dialog first
      try {
        Navigator.of(context).pop(); // Close loading
        print('🔥 DEBUG: Closed loading dialog');
      } catch (e) {
        print('⚠️ DEBUG: Could not close loading dialog: $e');
      }

      // Check if widget is still mounted before updating UI
      if (mounted) {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Feedback sent to admin!'),
              backgroundColor: Colors.green,
            ),
          );
          print('🔥 DEBUG: Showed success snackbar');

          setState(() {
            feedbackText = '';
          });
        } catch (e) {
          print('⚠️ DEBUG: Could not show success snackbar: $e');
        }
      } else {
        print('⚠️ DEBUG: Widget not mounted, skipping UI updates');
      }

      print('✅ Student feedback response: $response');
    } catch (e) {
      print('❌ DEBUG: Exception caught in student feedback submission');
      print('❌ DEBUG: Exception type: ${e.runtimeType}');
      print('❌ DEBUG: Exception message: ${e.toString()}');
      print('❌ DEBUG: Stack trace: ${StackTrace.current}');

      // Always close loading dialog first
      try {
        Navigator.of(context).pop(); // Close loading
        print('🔥 DEBUG: Closed loading dialog after error');
      } catch (dialogError) {
        print('⚠️ DEBUG: Could not close loading dialog: $dialogError');
      }

      print('🚨 Feedback submission error: $e');

      // Check if widget is still mounted before showing error snackbar
      if (mounted) {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
          print('🔥 DEBUG: Showed error snackbar');
        } catch (snackError) {
          print('⚠️ DEBUG: Could not show error snackbar: $snackError');
        }
      } else {
        print('⚠️ DEBUG: Widget not mounted, skipping error snackbar');
      }
    }
    print('🔥 DEBUG: _submitFeedback() method completed');
  }

  // 💳 Initialize Razorpay
  void _initializeRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  // 🎉 Handle Razorpay payment success
  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print('🎉 Payment Success: ${response.paymentId}');
    print('📧 Order ID: ${response.orderId}');
    print('🔐 Signature: ${response.signature}');

    setState(() {
      isProcessingPayment = true;
    });

    // Verify payment with backend (mock for now)
    _verifyTeacherFeePayment(response);
  }

  // ❌ Handle Razorpay payment error
  void _handlePaymentError(PaymentFailureResponse response) {
    print('❌ Payment Error: ${response.code} - ${response.message}');
    setState(() {
      isProcessingPayment = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '❌ Payment Failed: ${response.message ?? 'Unknown error'}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // 🏦 Handle external wallet
  void _handleExternalWallet(ExternalWalletResponse response) {
    print('🏦 External Wallet: ${response.walletName}');
    setState(() {
      isProcessingPayment = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('External wallet payments not supported yet.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  // 💰 Create teacher fee order (real API implementation)
  Future<Map<String, dynamic>> _createTeacherFeeOrder() async {
    try {
      return await PaymentService.createTeacherFeeOrder(
        teacherId: widget.teacherId,
        amount: 2200.0, // ₹2200 teacher fee
      );
    } catch (e) {
      print('❌ Error creating teacher fee order: $e');
      // Fallback to mock data if API fails
      return {
        'order': {
          'id': 'order_teacher_fee_${DateTime.now().millisecondsSinceEpoch}',
          'amount': 220000, // ₹2200 in paise
          'currency': 'INR',
          'status': 'created',
        },
      };
    }
  }

  // ✅ Verify teacher fee payment
  Future<void> _verifyTeacherFeePayment(PaymentSuccessResponse response) async {
    try {
      // Call real API for verification
      final verificationResponse = await PaymentService.verifyTeacherFeePayment(
        razorpayOrderId: response.orderId!,
        razorpayPaymentId: response.paymentId!,
        razorpaySignature: response.signature!,
        teacherId: widget.teacherId,
      );

      setState(() {
        isProcessingPayment = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Payment Successful! Teacher fee paid.'),
            backgroundColor: Colors.green,
          ),
        );

        // Refresh the payment status
        setState(() {});
      }
    } catch (e) {
      setState(() {
        isProcessingPayment = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Payment verification failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // 📱 Get user phone
  Future<String> _getUserPhone() async {
    try {
      return await SessionManager.getUserPhone() ?? '9999999999';
    } catch (e) {
      return '9999999999';
    }
  }

  // 📧 Get user email
  Future<String> _getUserEmail() async {
    try {
      final userName = await SessionManager.getUserName() ?? 'student';
      return '${userName.toLowerCase().replaceAll(' ', '')}@gyandooth.com';
    } catch (e) {
      return 'student@gyandooth.com';
    }
  }
}

// Data models
class SyllabusItem {
  final String title;
  final SyllabusStatus status;

  SyllabusItem({required this.title, required this.status});
}

enum SyllabusStatus { pending, completed }
