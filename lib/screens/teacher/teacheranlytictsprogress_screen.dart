import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/teacher_dashboard_provider.dart';
import '../../models/teacher_dashboard_model.dart';
import '../../theme/app_theme.dart';
import 'student_detail_analytics_screen.dart';

class TeacherAnalyticsProgressScreen extends ConsumerWidget {
  const TeacherAnalyticsProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacherDashboardState = ref.watch(teacherDashboardProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Progress'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async =>
              ref.read(teacherDashboardProvider.notifier).fetchDashboard(),
          child: teacherDashboardState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : teacherDashboardState.error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error,
                        color: theme.colorScheme.error,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Error: ${teacherDashboardState.error}',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => ref
                            .read(teacherDashboardProvider.notifier)
                            .fetchDashboard(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : teacherDashboardState.dashboard == null
              ? const Center(child: Text('No analytics data available'))
              : _AnalyticsContent(dashboard: teacherDashboardState.dashboard!),
        ),
      ),
    );
  }
}

class _AnalyticsContent extends StatelessWidget {
  final TeacherDashboard dashboard;
  const _AnalyticsContent({required this.dashboard});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _buildStatCard(
                'Total Students',
                dashboard.totalStudents.toString(),
                theme,
                Icons.people,
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                'Total Earnings',
                '₹${dashboard.totalEarnings}',
                theme,
                Icons.currency_rupee,
              ),
              const SizedBox(width: 12),
              _buildStatCard(
                'Avg. Fee/Student',
                '₹${dashboard.avgFeePerStudent}',
                theme,
                Icons.bar_chart,
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            'Student List',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          dashboard.students.isEmpty
              ? const Text('No students found.')
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dashboard.students.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final student = dashboard.students[i];
                    return Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  StudentDetailAnalyticsScreen(
                                    student: student,
                                  ),
                            ),
                          );
                        },
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            student.name.isNotEmpty ? student.name[0] : '?',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        title: Text(
                          student.name,
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Class ID: ${student.classId}',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              'Board ID: ${student.boardId}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                      ),
                    );
                  },
                ),
          const SizedBox(height: 28),
          Card(
            color: theme.colorScheme.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progress Overview',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Icon(
                              Icons.timeline,
                              color: theme.colorScheme.primary,
                              size: 32,
                            ),
                            const SizedBox(height: 6),
                            Text('Growth', style: theme.textTheme.bodyMedium),
                            Text(
                              'Stable',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Icon(Icons.star, color: Colors.amber, size: 32),
                            const SizedBox(height: 6),
                            Text('Rating', style: theme.textTheme.bodyMedium),
                            Text(
                              '4.8/5',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.amber[800],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Icon(
                              Icons.school,
                              color: theme.colorScheme.primary,
                              size: 32,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Experience',
                              style: theme.textTheme.bodyMedium,
                            ),
                            Text(
                              '2 yrs',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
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
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    ThemeData theme,
    IconData icon,
  ) {
    return Expanded(
      child: Card(
        color: theme.colorScheme.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: theme.colorScheme.primary, size: 28),
              const SizedBox(height: 8),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(label, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
