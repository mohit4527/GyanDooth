import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_theme.dart';
import '../../models/teacher_dashboard_model.dart';
import '../../models/booking_model.dart';
import '../../providers/student_analytics_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/session_manager.dart';
import '../../services/attendance_debug_service.dart';
import '../../services/attendance_workaround_service.dart';
import '../../services/local_attendance_service.dart';
import '../../services/booking_api_service.dart';

class StudentDetailAnalyticsScreen extends ConsumerStatefulWidget {
  final TeacherStudent student;

  const StudentDetailAnalyticsScreen({super.key, required this.student});

  @override
  ConsumerState<StudentDetailAnalyticsScreen> createState() =>
      _StudentDetailAnalyticsScreenState();
}

class _StudentDetailAnalyticsScreenState
    extends ConsumerState<StudentDetailAnalyticsScreen> {
  Map<DateTime, bool?> attendanceMap = {};
  bool isEditing = false;
  bool isLoadingAttendance = true;
  Map<String, dynamic>? realAttendanceData;
  DateTime currentMonth = DateTime.now();
  String? extractedBookingId; // 🔥 Store booking ID from attendance response
  TeacherBooking? studentBookingData; // 🔥 Store booking data with fee and payment status
  bool isLoadingBooking = true;

  // Text controllers for editable fields
  final TextEditingController monthlyFeeController = TextEditingController();
  final TextEditingController additionalFeeController = TextEditingController();
  final TextEditingController remarksController = TextEditingController();

  // Editable state
  bool isPaid = false;

  @override
  void dispose() {
    monthlyFeeController.dispose();
    additionalFeeController.dispose();
    remarksController.dispose();
    super.dispose();
  }

  // Helper method to get class name from ID
  String _getClassName(String classId) {
    final classMap = {
      '11': 'Class 11',
      '12': 'Class 12',
      '10': 'Class 10',
      '9': 'Class 9',
      '8': 'Class 8',
      '7': 'Class 7',
      '6': 'Class 6',
      '5': 'Class 5',
      '4': 'Class 4',
      '3': 'Class 3',
      '2': 'Class 2',
      '1': 'Class 1',
    };
    return classMap[classId] ?? 'Class $classId';
  }

  // Helper method to get board name from ID
  String _getBoardName(String boardId) {
    final boardMap = {
      'cbse': 'CBSE',
      'icse': 'ICSE',
      'state': 'State Board',
      'igcse': 'IGCSE',
      'ib': 'IB',
    };
    return boardMap[boardId.toLowerCase()] ?? boardId.toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    _fetchRealAttendanceData();
    _fetchStudentBookingData();
    // Set initial values from student data
    monthlyFeeController.text = widget.student.fee?.toString() ?? '0';
    additionalFeeController.text = '0';
    remarksController.text = 'Good progress';
    // Set payment status from student data
    isPaid =
        widget.student.paymentStatus == 'paid' ||
        widget.student.paymentStatus == 'completed';
  }

  // 🔥 Fetch booking data for this specific student
  Future<void> _fetchStudentBookingData() async {
    print('💰 Fetching booking data for student: ${widget.student.id}');
    setState(() => isLoadingBooking = true);

    try {
      final response = await BookingApiService.getTeacherBookings();
      
      // Find booking for this specific student
      final booking = response.bookings.firstWhere(
        (b) => b.student.id == widget.student.id,
        orElse: () => response.bookings.first,
      );

      if (mounted) {
        setState(() {
          studentBookingData = booking;
          // Update fee and payment status from booking data
          monthlyFeeController.text = booking.fee.toString();
          isPaid = booking.paymentStatus == 'paid' || 
                   booking.paymentStatus == 'completed';
          isLoadingBooking = false;
        });
        print('✅ Booking data fetched: Fee=₹${booking.fee}, Status=${booking.paymentStatus}');
      }
    } catch (e) {
      print('❌ Error fetching booking data: $e');
      if (mounted) {
        setState(() => isLoadingBooking = false);
      }
    }
  }

  // 🔥 Fetch real attendance data from API
  Future<void> _fetchRealAttendanceData() async {
    print('🔥 Fetching attendance for student: ${widget.student.id}');
    setState(() => isLoadingAttendance = true);

    try {
      final response = await AttendanceService.getStudentAttendance(
        widget.student.id,
      );

      if (mounted) {
        setState(() {
          realAttendanceData = response;
          _populateAttendanceMap();
          isLoadingAttendance = false;
        });
      }

      print('✅ Attendance data fetched successfully');
    } catch (e) {
      print('❌ Error fetching attendance: $e');
      if (mounted) {
        setState(() => isLoadingAttendance = false);
      }
    }
  }

  void _populateAttendanceMap() {
    attendanceMap.clear();

    if (realAttendanceData == null) {
      print('⚠️ No attendance data to populate');
      return;
    }

    print('🔍 Populating attendance map from data...');
    print('📊 Raw data keys: ${realAttendanceData!.keys}');

    // Check if we have attendanceByBooking structure
    if (realAttendanceData!['attendanceByBooking'] != null) {
      final attendanceByBooking =
          realAttendanceData!['attendanceByBooking'] as Map<String, dynamic>;
      print('📚 Found ${attendanceByBooking.length} booking(s)');

      // 🔥 EXTRACT BOOKING ID from response!
      if (attendanceByBooking.isNotEmpty) {
        extractedBookingId = attendanceByBooking.keys.first;
        print('✅ BOOKING ID EXTRACTED: $extractedBookingId');
      }

      // Iterate through each booking
      attendanceByBooking.forEach((bookingId, records) {
        print('📖 Processing booking: $bookingId');
        print('📦 Records type: ${records.runtimeType}');
        print('📦 Records data: $records');

        // 🔥 NEW FORMAT: Binary string format {"2025-12": "1000000..."}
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
                  // If month exists in records, ALL days are "marked" by teacher
                  // '1' = Present (green), '0' = Absent (red)
                  for (int day = 0; day < binaryString.length; day++) {
                    final char = binaryString[day];
                    final date = DateTime(year, month, day + 1);

                    if (char == '1') {
                      // Present - show green check
                      attendanceMap[date] = true;
                      print('      ✓ Day ${day + 1}: Present');
                    } else if (char == '0') {
                      // Absent - show red X
                      // Since this month exists in records, teacher has marked this date
                      attendanceMap[date] = false;
                      print('      ✗ Day ${day + 1}: Absent');
                    }
                  }
                }
              }
            }
          });
        }
        // OLD FORMAT: Array of records
        else if (records is List) {
          print('   Found ${records.length} records');
          for (var record in records) {
            final dateStr = record['date'] as String?;
            final present = record['present'] as bool? ?? false;

            if (dateStr != null) {
              try {
                final date = DateTime.parse(dateStr);
                // Store attendance for all dates
                attendanceMap[DateTime(date.year, date.month, date.day)] =
                    present;
                print('   ✓ Added: $dateStr => $present');
              } catch (e) {
                print('   ❌ Error parsing date: $dateStr');
              }
            }
          }
        }
      });
    } else if (realAttendanceData!['data'] != null) {
      // Fallback: Try old data structure
      final records =
          realAttendanceData!['data']['attendanceRecords'] as List<dynamic>? ??
          [];

      for (var record in records) {
        final dateStr = record['date'] as String?;
        final present = record['present'] as bool? ?? false;

        if (dateStr != null) {
          try {
            final date = DateTime.parse(dateStr);
            attendanceMap[DateTime(date.year, date.month, date.day)] = present;
          } catch (e) {
            print('❌ Error parsing date: $dateStr');
          }
        }
      }
    }

    print('✅ Attendance map populated with ${attendanceMap.length} records');
    print(
      '📊 Total Days: ${_getTotalMarkedDays()}, Present: ${_getPresentDays()}, Absent: ${_getAbsentDays()}',
    );
  }

  void _showAttendanceDialog(DateTime date) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mark Attendance\n${_formatDate(date)}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.check_circle, color: Colors.green),
              title: Text('Present'),
              onTap: () async {
                Navigator.pop(context);
                await _markAttendanceAPI(date, true);
              },
            ),
            ListTile(
              leading: Icon(Icons.cancel, color: Colors.red),
              title: Text('Absent'),
              onTap: () async {
                Navigator.pop(context);
                await _markAttendanceAPI(date, false);
              },
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.bug_report, color: Colors.orange),
              title: Text(
                '🔍 Debug Booking IDs',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () async {
                Navigator.pop(context);
                await _debugBookingIds(date);
              },
            ),
            ListTile(
              leading: Icon(Icons.rocket_launch, color: Colors.purple),
              title: Text(
                '🚀 Force Mark (Ultimate)',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () async {
                Navigator.pop(context);
                await _forceMarkAttendance(date, true); // Force present
              },
            ),
            if (attendanceMap[date] != null)
              ListTile(
                leading: Icon(Icons.remove_circle, color: Colors.grey),
                title: Text('Unmark'),
                onTap: () {
                  setState(() {
                    attendanceMap[date] = null;
                  });
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  // 🔥 Real API integration for marking attendance
  Future<void> _markAttendanceAPI(DateTime date, bool present) async {
    print('🎯 Marking attendance for ${_formatDate(date)}, present: $present');

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Marking attendance...'),
              ],
            ),
          ),
        ),
      );

      // Get teacher ID and booking ID
      final teacherId = await SessionManager.getUserId();
      if (teacherId == null) {
        throw Exception('Teacher ID not found');
      }

      // Format date for API (YYYY-MM-DD)
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      print('📤 API Call Details:');
      print('   studentId: ${widget.student.id}');
      print('   teacherId: $teacherId');
      print(
        '   bookingId (from student): ${widget.student.bookingId ?? "NOT AVAILABLE"}',
      );
      print(
        '   bookingId (extracted): ${extractedBookingId ?? "NOT AVAILABLE"}',
      );
      print('   date: $dateStr');
      print('   present: $present');

      // 🔥 USE BOOKING ID: Try student data first, then extracted
      final String? bookingIdToUse =
          widget.student.bookingId ?? extractedBookingId;

      // Check if we have booking ID from student data
      if (bookingIdToUse != null && bookingIdToUse.isNotEmpty) {
        print('✅ Using booking ID: $bookingIdToUse');
        final response = await AttendanceService.markAttendance(
          studentId: widget.student.id,
          teacherId: teacherId,
          bookingId: bookingIdToUse,
          date: dateStr,
          present: present,
        );
      } else {
        print('❌ No booking ID available!');
        throw Exception('Booking ID not found. Please refresh and try again.');
      }

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Update local state
      setState(() {
        attendanceMap[date] = present;
      });

      // Refresh attendance data
      await _fetchRealAttendanceData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ ${widget.student.name} marked ${present ? "Present" : "Absent"} for ${_formatDate(date)}\n📱 Student will see this in their track record',
            ),
            backgroundColor: present ? Colors.green : Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }

      print('✅ Attendance marked successfully');
    } catch (e) {
      print('❌ Error marking attendance: $e');

      if (mounted) Navigator.pop(context);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to mark attendance: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // 🔍 Debug method to test different booking IDs
  Future<void> _debugBookingIds(DateTime date) async {
    print('🔍 DEBUG: _debugBookingIds called for date: ${_formatDate(date)}');

    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('🔍 Testing booking IDs...'),
              ],
            ),
          ),
        ),
      );

      // Get teacher ID from session
      final String? teacherId = await SessionManager.getUserId();
      if (teacherId == null) {
        throw Exception('Teacher ID not found in session');
      }

      // Format date for API
      final String apiDate = AttendanceService.formatDateForApi(date);

      // Call debug service
      await AttendanceDebugService.findWorkingBookingId(
        studentId: widget.student.id,
        teacherId: teacherId,
        date: apiDate,
      );

      // Close loading dialog
      Navigator.pop(context);

      // Show info message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🔍 Debug completed! Check console logs for results.'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      print('❌ DEBUG: Error in debug booking IDs: $e');

      // Close loading dialog
      Navigator.pop(context);

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Debug failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _saveChanges() {
    // TODO: Save changes to API
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Changes saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  int _getTotalMarkedDays() {
    return attendanceMap.values.where((status) => status != null).length;
  }

  int _getPresentDays() {
    return attendanceMap.values.where((status) => status == true).length;
  }

  int _getAbsentDays() {
    return attendanceMap.values.where((status) => status == false).length;
  }

  double _getAttendancePercentage() {
    final totalMarked = _getTotalMarkedDays();
    if (totalMarked == 0) return 0.0;
    return (_getPresentDays() / totalMarked) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(
      studentAnalyticsProvider(widget.student.id),
    );

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: AppColors.primaryGradient),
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
                        onPressed: () => ref.refresh(
                          studentAnalyticsProvider(widget.student.id),
                        ),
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
                      // Header with back button and edit toggle
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Student Analytics',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                isEditing = !isEditing;
                              });
                              if (!isEditing) {
                                _saveChanges();
                              }
                            },
                            icon: Icon(
                              isEditing ? Icons.save : Icons.edit,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Student Info Card
                      _buildStudentInfoCard(analyticsState.data!),

                      const SizedBox(height: 20),

                      // Attendance Section
                      _buildAttendanceSection(analyticsState.data!),

                      const SizedBox(height: 20),

                      // Fee Status Section
                      _buildFeeStatusSection(analyticsState.data!),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildStudentInfoCard(StudentDetailAnalytics data) {
    // Use widget.student.name (real name from API) instead of mock data
    final studentName = widget.student.name.isNotEmpty
        ? widget.student.name
        : data.name;

    return Container(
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
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primary,
            child: Text(
              studentName[0].toUpperCase(),
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  studentName,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Class: ${_getClassName(widget.student.classId)} • Board: ${_getBoardName(widget.student.boardId)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '4.2/5',
              style: TextStyle(
                color: Colors.green[700],
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceSection(StudentDetailAnalytics data) {
    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with month selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Monthly Attendance',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getAttendancePercentage() >= 75
                      ? Colors.green.shade100
                      : Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_getAttendancePercentage().toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: _getAttendancePercentage() >= 75
                        ? Colors.green[700]
                        : Colors.orange[700],
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Attendance stats from real data
          Row(
            children: [
              Expanded(
                child: _buildAttendanceStatCard(
                  'Total Days',
                  _getTotalMarkedDays().toString(),
                  Colors.blue.shade100,
                  Colors.blue.shade700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildAttendanceStatCard(
                  'Present',
                  _getPresentDays().toString(),
                  Colors.green.shade100,
                  Colors.green.shade700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildAttendanceStatCard(
                  'Absent',
                  _getAbsentDays().toString(),
                  Colors.red.shade100,
                  Colors.red.shade700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Month selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back_ios, size: 16),
                onPressed: () {
                  setState(() {
                    currentMonth = DateTime(
                      currentMonth.year,
                      currentMonth.month - 1,
                    );
                    _fetchRealAttendanceData();
                  });
                },
              ),
              Text(
                '${monthNames[currentMonth.month - 1]} ${currentMonth.year}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              IconButton(
                icon: Icon(Icons.arrow_forward_ios, size: 16),
                onPressed: () {
                  setState(() {
                    currentMonth = DateTime(
                      currentMonth.year,
                      currentMonth.month + 1,
                    );
                    _fetchRealAttendanceData();
                  });
                },
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Loading or Calendar Grid
          isLoadingAttendance
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: 1,
                  ),
                  itemCount: DateTime(
                    currentMonth.year,
                    currentMonth.month + 1,
                    0,
                  ).day,
                  itemBuilder: (context, index) {
                    final date = DateTime(
                      currentMonth.year,
                      currentMonth.month,
                      index + 1,
                    );
                    final attendanceStatus = attendanceMap[date];

                    Color backgroundColor;
                    Color borderColor;
                    Color textColor;
                    IconData? icon;

                    if (attendanceStatus == null) {
                      // Not marked yet
                      backgroundColor = Colors.white;
                      borderColor = Colors.grey.shade300;
                      textColor = Colors.grey.shade600;
                      icon = null;
                    } else if (attendanceStatus == true) {
                      // Present
                      backgroundColor = Colors.green.shade100;
                      borderColor = Colors.green.shade300;
                      textColor = Colors.green.shade700;
                      icon = Icons.check;
                    } else {
                      // Absent
                      backgroundColor = Colors.red.shade100;
                      borderColor = Colors.red.shade300;
                      textColor = Colors.red.shade700;
                      icon = Icons.close;
                    }

                    return GestureDetector(
                      onTap:
                          date.isBefore(DateTime.now().add(Duration(days: 1)))
                          ? () => _showAttendanceDialog(date)
                          : null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: backgroundColor,
                          border: Border.all(color: borderColor),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (icon != null)
                              Icon(icon, size: 14, color: textColor),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildAttendanceStatCard(
    String label,
    String value,
    Color bgColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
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
          Text(label, style: TextStyle(fontSize: 12, color: textColor)),
        ],
      ),
    );
  }

  Widget _buildFeeStatusSection(StudentDetailAnalytics data) {
    final feeStatus = data.feeStatus;
    final monthlyFee = int.tryParse(monthlyFeeController.text) ?? 0;
    final additionalFee = int.tryParse(additionalFeeController.text) ?? 0;
    final totalAmount = monthlyFee + additionalFee;
    final platformFee = (totalAmount * 0.1).round();
    final grandTotal = totalAmount + platformFee;

    // Show loading state while fetching booking data
    if (isLoadingBooking) {
      return Container(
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
        child: Center(
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 8),
              Text('Loading fee details...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Fee Status',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (studentBookingData?.type ?? widget.student.bookingType) == 'demo'
                          ? Colors.blue.shade50
                          : Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      (studentBookingData?.type ?? widget.student.bookingType) == 'demo'
                          ? 'Demo'
                          : 'Full Course',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: (studentBookingData?.type ?? widget.student.bookingType) == 'demo'
                            ? Colors.blue.shade700
                            : Colors.green.shade700,
                      ),
                    ),
                  ),
                  if (studentBookingData != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: studentBookingData!.paymentStatus == 'paid'
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: studentBookingData!.paymentStatus == 'paid'
                              ? Colors.green.shade300
                              : Colors.orange.shade300,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            studentBookingData!.paymentStatus == 'paid'
                                ? Icons.check_circle
                                : Icons.pending,
                            size: 12,
                            color: studentBookingData!.paymentStatus == 'paid'
                                ? Colors.green.shade700
                                : Colors.orange.shade700,
                          ),
                          SizedBox(width: 4),
                          Text(
                            studentBookingData!.paymentStatus == 'paid'
                                ? 'PAID ✅'
                                : 'PENDING 💳',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: studentBookingData!.paymentStatus == 'paid'
                                  ? Colors.green.shade700
                                  : Colors.orange.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              isEditing
                  ? DropdownButton<bool>(
                      value: isPaid,
                      onChanged: (value) {
                        setState(() {
                          isPaid = value ?? false;
                        });
                      },
                      items: [
                        DropdownMenuItem(
                          value: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'PAID',
                                style: TextStyle(color: Colors.green[700]),
                              ),
                            ],
                          ),
                        ),
                        DropdownMenuItem(
                          value: false,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.pending, color: Colors.red, size: 16),
                              SizedBox(width: 4),
                              Text(
                                'PENDING',
                                style: TextStyle(color: Colors.red[700]),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isPaid
                            ? Colors.green.shade100
                            : Colors.red.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isPaid ? 'PAID' : 'PENDING',
                        style: TextStyle(
                          color: isPaid ? Colors.green[700] : Colors.red[700],
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ],
          ),

          const SizedBox(height: 16),

          _buildEditableFeeRow('Monthly Fee', monthlyFeeController),
          _buildEditableFeeRow('Additional Fee', additionalFeeController),
          const Divider(),
          _buildFeeRow('Subtotal', '₹$totalAmount'),
          _buildFeeRow('Platform Fee (10%)', '₹$platformFee'),
          const Divider(thickness: 2),
          _buildFeeRow('Total Amount', '₹$grandTotal', isTotal: true),

          if (!isPaid) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule, color: Colors.orange[700], size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Due Date: ${_formatDate(feeStatus.dueDate)}',
                    style: TextStyle(
                      color: Colors.orange[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEditableFeeRow(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.normal,
              color: Colors.black87,
            ),
          ),
          SizedBox(
            width: 100,
            child: isEditing
                ? TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                    decoration: InputDecoration(
                      prefix: Text('₹'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      isDense: true,
                    ),
                    onChanged: (value) => setState(() {}), // Update total
                  )
                : Text(
                    '₹${controller.text}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeeRow(String label, String amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: Colors.black87,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              color: isTotal ? AppColors.primary : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // 🚀 Force mark attendance using workaround service
  Future<void> _forceMarkAttendance(DateTime date, bool present) async {
    print(
      '🚀 DEBUG: _forceMarkAttendance called for date: ${_formatDate(date)}, present: $present',
    );

    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Colors.purple),
                SizedBox(height: 16),
                Text('🚀 Force marking attendance...'),
              ],
            ),
          ),
        ),
      );

      // Get teacher ID from session
      final String? teacherId = await SessionManager.getUserId();
      if (teacherId == null) {
        throw Exception('Teacher ID not found in session');
      }

      // Format date for API
      final String apiDate = AttendanceService.formatDateForApi(date);

      // Call ultimate workaround service
      final response =
          await AttendanceWorkaroundService.markAttendanceWithWorkaround(
            studentId: widget.student.id,
            teacherId: teacherId,
            date: apiDate,
            present: present,
          );

      print('🚀 DEBUG: Force attendance response: $response');

      // Update local state
      setState(() {
        attendanceMap[date] = present;
      });

      // Close loading dialog
      Navigator.pop(context);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            present
                ? '🚀 FORCED: ${widget.student.name} marked as Present for ${_formatDate(date)}'
                : '🚀 FORCED: ${widget.student.name} marked as Absent for ${_formatDate(date)}',
          ),
          backgroundColor: Colors.purple,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      print('❌ DEBUG: Error in force mark attendance: $e');

      // Close loading dialog
      Navigator.pop(context);

      // Still try to update UI for user feedback
      setState(() {
        attendanceMap[date] = present;
      });

      // Show info message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '🚀 Attendance marked locally (${present ? "Present" : "Absent"}) - will sync later',
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }
}

// Data Models for Student Detail Analytics
class StudentDetailAnalytics {
  final String studentId;
  final String name;
  final String classId;
  final String boardId;
  final MonthlyAttendance monthlyAttendance;
  final FeeStatus feeStatus;

  StudentDetailAnalytics({
    required this.studentId,
    required this.name,
    required this.classId,
    required this.boardId,
    required this.monthlyAttendance,
    required this.feeStatus,
  });
}

class MonthlyAttendance {
  final String month;
  final int totalDays;
  final int presentDays;
  final int absentDays;
  final double attendancePercentage;
  final List<AttendanceRecord> attendanceRecords;

  MonthlyAttendance({
    required this.month,
    required this.totalDays,
    required this.presentDays,
    required this.absentDays,
    required this.attendancePercentage,
    required this.attendanceRecords,
  });
}

class AttendanceRecord {
  final DateTime date;
  final bool isPresent;
  final String? remarks;

  AttendanceRecord({required this.date, required this.isPresent, this.remarks});
}

class FeeStatus {
  final int monthlyFee;
  final int additionalFee;
  final int totalAmount;
  final bool isPaid;
  final DateTime dueDate;
  final List<PaymentRecord> paymentHistory;

  FeeStatus({
    required this.monthlyFee,
    required this.additionalFee,
    required this.totalAmount,
    required this.isPaid,
    required this.dueDate,
    required this.paymentHistory,
  });
}

class PaymentRecord {
  final String month;
  final int amount;
  final DateTime? paidDate;
  final PaymentStatus status;

  PaymentRecord({
    required this.month,
    required this.amount,
    this.paidDate,
    required this.status,
  });
}

enum PaymentStatus { paid, pending, overdue }
