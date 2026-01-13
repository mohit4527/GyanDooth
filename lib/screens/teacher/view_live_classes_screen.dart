import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/SuperBoard/feature/superboard/presentation/pages/agora_session_page.dart';
import '../../SuperBoard/core/enums.dart';
import '../../providers/live_classes_list_provider.dart';
import '../../models/live_classes_list_model.dart';
import '../../theme/app_theme.dart';
import '../../services/debug_helper.dart';

class ViewLiveClassesScreen extends ConsumerStatefulWidget {
  const ViewLiveClassesScreen({super.key});

  @override
  ConsumerState<ViewLiveClassesScreen> createState() =>
      _ViewLiveClassesScreenState();
}

class _ViewLiveClassesScreenState extends ConsumerState<ViewLiveClassesScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch live classes and print debug info
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(liveClassesListProvider.notifier).fetchLiveClasses();
      _printDebugInfo();
    });
  }

  Future<void> _printDebugInfo() async {
    print('=== ViewLiveClassesScreen Debug Info ===');
    await DebugHelper.printDebugReport();
  }

  @override
  Widget build(BuildContext context) {
    final liveClassesState = ref.watch(liveClassesListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        title: const Text('My Schedule Classes'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(liveClassesListProvider.notifier).refreshLiveClasses(),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async =>
              ref.read(liveClassesListProvider.notifier).fetchLiveClasses(),
          child: liveClassesState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : liveClassesState.error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.error,
                          size: 64,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Unable to Load Classes',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          liveClassesState.error!,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => ref
                                  .read(liveClassesListProvider.notifier)
                                  .fetchLiveClasses(),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                // Clear error and show empty state
                                ref
                                    .read(liveClassesListProvider.notifier)
                                    .clearError();
                              },
                              icon: const Icon(Icons.close),
                              label: const Text('Dismiss'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : liveClassesState.liveClassesResponse == null
              ? const Center(child: Text('No live classes available'))
              : _LiveClassesContent(
                  response: liveClassesState.liveClassesResponse!,
                ),
        ),
      ),
    );
  }
}

class _LiveClassesContent extends StatelessWidget {
  final LiveClassesResponse response;
  const _LiveClassesContent({required this.response});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (response.liveClasses.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.video_call_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No live classes found'),
            SizedBox(height: 8),
            Text(
              'Create your first live class to get started!',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Stats Row
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Classes',
                  response.liveClasses.length.toString(),
                  Icons.video_library,
                  theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Active Students',
                  response.liveClasses
                      .fold(0, (sum, liveClass) => sum + liveClass.joinedCount)
                      .toString(),
                  Icons.people,
                  theme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Text(
            'Live Classes',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // Live Classes List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: response.liveClasses.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final liveClass = response.liveClasses[index];
              return _LiveClassCard(liveClass: liveClass);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    ThemeData theme,
  ) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveClassCard extends StatelessWidget {
  final LiveClass liveClass;
  const _LiveClassCard({required this.liveClass});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLive = true; //_isLiveNow();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.lightGradient,
          borderRadius: BorderRadius.circular(16),
          border: isLive ? Border.all(color: Colors.red, width: 2) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isLive ? Colors.red : AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLive ? Icons.circle : Icons.video_camera_front,
                          size: 12,
                          color: isLive ? Colors.white : AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isLive ? 'LIVE' : liveClass.liveStreamId,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isLive ? Colors.white : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  _buildModeChip(),
                ],
              ),
              const SizedBox(height: 12),

              // Topic and Class Info
              Text(
                liveClass.topic,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${liveClass.classLevel} • ${liveClass.medium}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 12),

              // Time Info
              Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    _formatTimeRange(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Students Info
              Row(
                children: [
                  Icon(Icons.people, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${liveClass.joinedCount} joined',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  if (liveClass.seats != null) ...[
                    Text(
                      ' • ${liveClass.seats} seats',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),

              // Students Lists
              if (liveClass.joinedStudents.isNotEmpty ||
                  liveClass.assignedStudents.isNotEmpty) ...[
                const SizedBox(height: 12),
                if (liveClass.joinedStudents.isNotEmpty) ...[
                  Text(
                    'Joined Students:',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    children: liveClass.joinedStudents
                        .map(
                          (student) => Chip(
                            label: Text(
                              student.name,
                              style: const TextStyle(fontSize: 10),
                            ),
                            backgroundColor: Colors.green.shade100,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (liveClass.assignedStudents.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Assigned Students:',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    children: liveClass.assignedStudents
                        .map(
                          (student) => Chip(
                            label: Text(
                              student.name,
                              style: const TextStyle(fontSize: 10),
                            ),
                            backgroundColor: Colors.blue.shade100,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],

              const SizedBox(height: 12),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isLive
                          ? () => _joinLiveStream(true, context)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isLive ? Colors.red : Colors.grey,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(isLive ? Icons.play_arrow : Icons.schedule),
                      label: Text(isLive ? 'Host Live' : 'Scheduled'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _showClassDetails(context),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.info_outline),
                    label: const Text('Details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: liveClass.mode == 'all'
            ? Colors.green.shade100
            : Colors.orange.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        liveClass.mode == 'all' ? 'All Students' : 'Selected',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: liveClass.mode == 'all'
              ? Colors.green.shade800
              : Colors.orange.shade800,
        ),
      ),
    );
  }

  bool _isLiveNow() {
    final now = DateTime.now();
    return now.isAfter(liveClass.startTime) && now.isBefore(liveClass.endTime);
  }

  String _formatTimeRange() {
    final startTime =
        '${liveClass.startTime.hour.toString().padLeft(2, '0')}:${liveClass.startTime.minute.toString().padLeft(2, '0')}';
    final endTime =
        '${liveClass.endTime.hour.toString().padLeft(2, '0')}:${liveClass.endTime.minute.toString().padLeft(2, '0')}';
    return '$startTime - $endTime';
  }

  void _joinLiveStream(bool isHost, BuildContext context) {
    if (liveClass.liveStreamId.isEmpty ||
        liveClass.userId.isEmpty ||
        liveClass.username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MainSessionPage(
          role: UserRole.host,
          joinRoomId: liveClass.liveStreamId,
        ),
      ),
    );
  }

  void _showClassDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(liveClass.topic),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Stream ID: ${liveClass.liveStreamId}'),
            Text('Class: ${liveClass.classLevel}'),
            Text('Medium: ${liveClass.medium}'),
            Text('Mode: ${liveClass.mode}'),
            if (liveClass.seats != null) Text('Seats: ${liveClass.seats}'),
            Text('Created: ${liveClass.createdAt.toString().split('.')[0]}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
