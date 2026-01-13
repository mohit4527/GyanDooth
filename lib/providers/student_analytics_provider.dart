import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../screens/teacher/student_detail_analytics_screen.dart';

// Provider for student analytics data
final studentAnalyticsProvider =
    StateNotifierProvider.family<
      StudentAnalyticsNotifier,
      StudentAnalyticsState,
      String
    >((ref, studentId) => StudentAnalyticsNotifier(studentId));

class StudentAnalyticsNotifier extends StateNotifier<StudentAnalyticsState> {
  final String studentId;

  StudentAnalyticsNotifier(this.studentId)
    : super(StudentAnalyticsState.loading()) {
    fetchStudentAnalytics();
  }

  Future<void> fetchStudentAnalytics() async {
    try {
      state = StudentAnalyticsState.loading();

      // TODO: Replace with actual API call
      // final response = await http.get('/api/students/$studentId/analytics');
      // final data = json.decode(response.body);

      // Simulate API call
      await Future.delayed(Duration(seconds: 1));

      final studentData = StudentDetailAnalytics(
        studentId: studentId,
        name: 'Rishabh Kumar', // This will come from API
        classId: 'Class 10',
        boardId: 'CBSE',
        monthlyAttendance: MonthlyAttendance(
          month: 'November 2025',
          totalDays: 22,
          presentDays: 18,
          absentDays: 4,
          attendancePercentage: 81.8,
          attendanceRecords: _generateAttendanceRecords(),
        ),
        feeStatus: FeeStatus(
          monthlyFee: 2000,
          additionalFee: 200,
          totalAmount: 2200,
          isPaid: false,
          dueDate: DateTime(2025, 11, 30),
          paymentHistory: _generatePaymentHistory(),
        ),
      );

      state = StudentAnalyticsState.loaded(studentData);
    } catch (e) {
      state = StudentAnalyticsState.error(e.toString());
    }
  }

  List<AttendanceRecord> _generateAttendanceRecords() {
    final records = <AttendanceRecord>[];
    final now = DateTime.now();

    for (int i = 1; i <= 22; i++) {
      final date = DateTime(now.year, now.month, i);
      final isPresent = i % 5 != 0; // Every 5th day absent for demo

      records.add(
        AttendanceRecord(
          date: date,
          isPresent: isPresent,
          remarks: isPresent ? null : 'No reason provided',
        ),
      );
    }

    return records;
  }

  List<PaymentRecord> _generatePaymentHistory() {
    return [
      PaymentRecord(
        month: 'October 2025',
        amount: 2200,
        paidDate: DateTime(2025, 10, 5),
        status: PaymentStatus.paid,
      ),
      PaymentRecord(
        month: 'September 2025',
        amount: 2200,
        paidDate: DateTime(2025, 9, 8),
        status: PaymentStatus.paid,
      ),
      PaymentRecord(
        month: 'November 2025',
        amount: 2200,
        paidDate: null,
        status: PaymentStatus.pending,
      ),
    ];
  }

  Future<void> refresh() async {
    await fetchStudentAnalytics();
  }
}

class StudentAnalyticsState {
  final bool isLoading;
  final StudentDetailAnalytics? data;
  final String? error;

  StudentAnalyticsState({required this.isLoading, this.data, this.error});

  factory StudentAnalyticsState.loading() =>
      StudentAnalyticsState(isLoading: true);

  factory StudentAnalyticsState.loaded(StudentDetailAnalytics data) =>
      StudentAnalyticsState(isLoading: false, data: data);

  factory StudentAnalyticsState.error(String error) =>
      StudentAnalyticsState(isLoading: false, error: error);
}
