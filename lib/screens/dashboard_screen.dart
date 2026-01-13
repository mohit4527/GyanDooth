import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/dashboard_provider.dart';
import '../models/dashboard_model.dart';

class StudentTrackScreen extends ConsumerWidget {
  const StudentTrackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(dashboardProvider.notifier).refreshDashboard(),
          ),
        ],
      ),
      body: SafeArea(
        child: dashboardState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : dashboardState.error != null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Error: ${dashboardState.error}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () =>
                          ref.read(dashboardProvider.notifier).fetchDashboard(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : dashboardState.dashboard == null
            ? const Center(child: Text('No data available'))
            : _DashboardContent(dashboard: dashboardState.dashboard!),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final StudentDashboard dashboard;
  const _DashboardContent({required this.dashboard});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text('Average Score', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    dashboard.avgScore,
                    style: theme.textTheme.displayMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Recent Tests', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          dashboard.recentTests.isEmpty
              ? const Text('No recent tests.')
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dashboard.recentTests.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final test = dashboard.recentTests[i];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        title: Text(
                          test.testTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Teacher: ${test.teacherName}'),
                            Text(
                              'Date: ${test.date.toLocal().toString().split(' ')[0]}',
                            ),
                            if (test.remarks != null)
                              Text('Remarks: ${test.remarks}'),
                          ],
                        ),
                        trailing: test.score != null
                            ? CircleAvatar(
                                backgroundColor:
                                    theme.colorScheme.primaryContainer,
                                child: Text(
                                  '${test.score}',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              )
                            : const Icon(Icons.pending, color: Colors.orange),
                      ),
                    );
                  },
                ),
          const SizedBox(height: 24),
          Text('Books Bought', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          dashboard.books.bought.isEmpty
              ? const Text('No books bought.')
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dashboard.books.bought.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final book = dashboard.books.bought[i];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        title: Text(
                          book.book.title,
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          'Author: ${book.book.author}\nStatus: ${book.status}',
                        ),
                        trailing: Text(
                          '₹${book.book.price}',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    );
                  },
                ),
          const SizedBox(height: 24),
          Text('Upcoming Payments', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          dashboard.upcomingPayments.isEmpty
              ? const Text('No upcoming payments.')
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dashboard.upcomingPayments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final payment = dashboard.upcomingPayments[i];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        title: Text(
                          payment.description,
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          'Due: ${payment.dueDate.toLocal().toString().split(' ')[0]}',
                        ),
                        trailing: Text(
                          '₹${payment.amount}',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
