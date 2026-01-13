import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../providers/booking_provider.dart';
import '../../models/booking_model.dart';

class StudentBookingsScreen extends ConsumerStatefulWidget {
  const StudentBookingsScreen({super.key});

  @override
  ConsumerState<StudentBookingsScreen> createState() =>
      _StudentBookingsScreenState();
}

class _StudentBookingsScreenState extends ConsumerState<StudentBookingsScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch student bookings when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(studentBookingsProvider.notifier).fetchStudentBookings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bookingsState = ref.watch(studentBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'My Booking Requests',
          style: TextStyle(color: AppColors.cardBackground),
        ),
        iconTheme: const IconThemeData(color: AppColors.cardBackground),
        actions: [
          IconButton(
            onPressed: () {
              ref.read(studentBookingsProvider.notifier).fetchStudentBookings();
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              const SectionTitle(
                icon: Icons.book_online,
                title: 'Your Tuition Requests',
              ),
              const SizedBox(height: 16),

              // Bookings List
              Expanded(child: _buildContent(bookingsState)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(StudentBookingsState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColors.danger),
            const SizedBox(height: 16),
            Text(
              'Error: ${state.error}',
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                ref
                    .read(studentBookingsProvider.notifier)
                    .fetchStudentBookings();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.response?.bookings.isEmpty ?? true) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.book_outlined, size: 64, color: AppColors.textSecondary),
            SizedBox(height: 16),
            Text(
              'No booking requests found',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Start by booking a demo session with teachers',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(studentBookingsProvider.notifier).fetchStudentBookings();
      },
      child: ListView.builder(
        itemCount: state.response!.bookings.length,
        itemBuilder: (context, index) {
          final booking = state.response!.bookings[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: _buildBookingCard(booking),
          );
        },
      ),
    );
  }

  Widget _buildBookingCard(StudentBooking booking) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.lightGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppColors.defaultShadow],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Teacher name and type
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.accentLight,
                    child: Text(
                      booking.teacher.name.isNotEmpty
                          ? booking.teacher.name[0].toUpperCase()
                          : 'T',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.teacher.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${booking.type.toUpperCase()} Session',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(booking.status),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      booking.status.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Teacher details
              if (booking.teacher.subjects.isNotEmpty) ...[
                _buildDetailRow('Subjects', booking.teacher.subjectsString),
              ],
              if (booking.teacher.classes.isNotEmpty) ...[
                _buildDetailRow('Classes', booking.teacher.classesString),
              ],
              _buildDetailRow('Medium', booking.teacher.medium),
              if (booking.teacher.mode.isNotEmpty) ...[
                _buildDetailRow('Mode', booking.teacher.modeString),
              ],

              const Divider(height: 20),

              // Booking details
              _buildDetailRow('Demo Fee', '₹${booking.fee}'),
              _buildDetailRow('Teacher Fee', '₹${booking.teacher.fee}/month'),
              _buildDetailRow('Date & Time', _formatDateTime(booking.date)),
              if (booking.notes.isNotEmpty) ...[
                _buildDetailRow('Notes', booking.notes),
              ],

              const SizedBox(height: 8),

              // Created date
              Text(
                'Requested on ${_formatDate(booking.createdAt)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year;
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '$day/$month/$year at $hour:$minute';
    } catch (e) {
      return dateString;
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
      case 'accepted':
        return AppColors.success;
      case 'cancelled':
      case 'rejected':
        return AppColors.danger;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
