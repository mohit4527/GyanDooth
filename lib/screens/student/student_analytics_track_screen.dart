import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/booked_teachers_provider.dart';
import '../../theme/app_theme.dart';
import 'student_teacher_detail_screen.dart';

/// 🎓 Student Track Analytics Screen
/// Shows all booked teachers with their analytics (attendance, fee status)
class StudentAnalyticsTrackScreen extends ConsumerWidget {
  const StudentAnalyticsTrackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookedTeachersProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Track & Progress'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async =>
              ref.read(bookedTeachersProvider.notifier).fetchBookedTeachers(),
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.error != null
              ? _buildErrorWidget(context, ref, state.error!)
              : state.teachers?.isEmpty ?? true
              ? _buildEmptyWidget()
              : _buildContent(context, state.teachers!, theme),
        ),
      ),
    );
  }

  Widget _buildErrorWidget(BuildContext context, WidgetRef ref, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text(
            'Error Loading Teachers',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              ref.read(bookedTeachersProvider.notifier).clearError();
              ref.read(bookedTeachersProvider.notifier).fetchBookedTeachers();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Teachers Booked',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Book a teacher to track your progress',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<BookedTeacher> teachers,
    ThemeData theme,
  ) {
    // Filter active teachers (paid/completed status)
    final activeTeachers = teachers
        .where(
          (t) =>
              t.paymentStatus == 'completed' ||
              t.paymentStatus == 'paid' ||
              t.status == 'accepted',
        )
        .toList();

    final pendingTeachers = teachers
        .where((t) => t.paymentStatus == 'pending' || t.status == 'pending')
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Stats Row
          Row(
            children: [
              _buildStatCard(
                'Total Teachers',
                teachers.length.toString(),
                theme,
                Icons.people,
                Colors.blue,
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                'Active',
                activeTeachers.length.toString(),
                theme,
                Icons.verified,
                Colors.green,
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                'Pending',
                pendingTeachers.length.toString(),
                theme,
                Icons.pending,
                Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Active Teachers Section
          if (activeTeachers.isNotEmpty) ...[
            Text(
              'Active Teachers',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: activeTeachers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                return _buildTeacherCard(
                  context,
                  activeTeachers[i],
                  theme,
                  isActive: true,
                );
              },
            ),
            const SizedBox(height: 28),
          ],

          // Pending Teachers Section
          if (pendingTeachers.isNotEmpty) ...[
            Text(
              'Pending Bookings',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pendingTeachers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                return _buildTeacherCard(
                  context,
                  pendingTeachers[i],
                  theme,
                  isActive: false,
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    ThemeData theme,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherCard(
    BuildContext context,
    BookedTeacher teacher,
    ThemeData theme, {
    required bool isActive,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isActive ? Colors.green.shade200 : Colors.orange.shade200,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: isActive
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        StudentTeacherDetailScreen(teacher: teacher),
                  ),
                );
              }
            : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                backgroundColor: isActive
                    ? theme.colorScheme.primaryContainer
                    : Colors.orange.shade100,
                radius: 28,
                child: Text(
                  teacher.teacherName != null && teacher.teacherName!.isNotEmpty
                      ? teacher.teacherName![0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isActive
                        ? theme.colorScheme.primary
                        : Colors.orange.shade700,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Teacher Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher.teacherName ?? 'Unknown Teacher',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.attach_money,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '₹${teacher.fee ?? 'N/A'}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          teacher.bookingType == 'demo'
                              ? Icons.play_circle_outline
                              : Icons.school,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          teacher.bookingType == 'demo' ? 'Demo' : 'Full',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? Colors.green.shade100
                            : Colors.orange.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isActive ? 'Active' : 'Pending Payment',
                        style: TextStyle(
                          color: isActive
                              ? Colors.green.shade700
                              : Colors.orange.shade700,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Arrow Icon (only for active)
              if (isActive)
                Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                  color: Colors.grey[400],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
