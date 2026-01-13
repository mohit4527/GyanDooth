import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/screens/teacher/teacher_host_live_screen.dart';
import 'package:gyan_dooth/screens/teacher/teacher_profile_screen.dart';
import 'package:gyan_dooth/screens/teacher/teacher_requests_screen.dart';
import 'package:gyan_dooth/screens/teacher/teacher_schedule_screen.dart';
import 'package:gyan_dooth/screens/teacher/teacheranlytictsprogress_screen.dart';
import 'package:gyan_dooth/screens/teacher/upload_material_screen.dart';
import 'package:gyan_dooth/screens/teacher/upload_test_screen.dart';
import '../../SuperBoard/superboard_module.dart';
import '../../common/CommonFun.dart';
import '../../providers/teacher_dashboard_provider.dart';
import '../../services/session_manager.dart';
import '../../services/feedback_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'book_sell_screen.dart';
import 'book_list_screen.dart';

class TeacherDashboardScreen extends ConsumerStatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  ConsumerState<TeacherDashboardScreen> createState() =>
      _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState
    extends ConsumerState<TeacherDashboardScreen> {
  @override
  initState() {
    super.initState();
    Future.microtask(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // App Header
                Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [AppColors.defaultShadow],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.school,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'GyanDoot',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const SuperBoardModule(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.search,
                                    color: Colors.white,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {},
                                  icon: const Icon(
                                    Icons.notifications,
                                    color: Colors.white,
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    if (value == 'logout') {
                                      await handleLogout(context);
                                    } else if (value == 'profile') {
                                      final token =
                                          await SessionManager.getUserToken() ??
                                          '';
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              TeacherProfileScreen()
                                        ),
                                      );
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'profile',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.person,
                                            color: AppColors.primary,
                                          ),
                                          SizedBox(width: 12),
                                          Text('Profile'),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      value: 'logout',
                                      child: Row(
                                        children: [
                                          Icon(Icons.logout, color: Colors.red),
                                          SizedBox(width: 12),
                                          Text(
                                            'Logout',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  icon: const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Teacher Info Card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CustomChip(
                                  text: 'Teacher / Educator',
                                  backgroundColor: AppColors.accentLight,
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Welcome, Teacher ✨',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Status: Pending',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          CustomChip(
                            text: 'Earnings: ₹0',
                            icon: Icons.currency_rupee,
                            backgroundColor: AppColors.accentLight,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Teacher Action Cards Grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.0,
                  children: [
                    _buildActionCard(
                      context,
                      Icons.inbox,
                      'New Requests',
                      '0 pending',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TeacherRequestsScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.calendar_today,
                      'Class Schedule',
                      'Manage',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TeacherScheduleScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.video_camera_front,
                      'Host Live',
                      'Video + Whiteboard',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TeacherHostLiveScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.upload_file,
                      'Upload Material',
                      'PDFs/Notes',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const UploadMaterialScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.store,
                      'Sell Books',
                      'Post for sale',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BookSellScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.shopping_cart,
                      'Browse Books',
                      'Buy from others',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BookListScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.person_outline,
                      'Track',
                      'Analytics & Progress',
                      () {
                        ref
                            .read(teacherDashboardProvider.notifier)
                            .fetchDashboard();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                TeacherAnalyticsProgressScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.trending_up,
                      'Upload TestSheet',
                      'Test Upload for Students',
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const UploadTestScreen(),
                          ),
                        );
                      },
                    ),
                    _buildActionCard(
                      context,
                      Icons.feedback,
                      'Send Feedback',
                      'Message to Admin',
                      () => _showFeedbackDialog(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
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
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 32, color: AppColors.primary),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFeedbackDialog(BuildContext context) {
    String feedbackText = '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.feedback, color: AppColors.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Send Feedback to Admin',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Share your thoughts, suggestions, or report any issues:',
                  style: TextStyle(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (value) => feedbackText = value,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Type your feedback here...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => _submitTeacherFeedback(context, feedbackText),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Send Feedback'),
            ),
          ],
        );
      },
    );
  }

  void _submitTeacherFeedback(BuildContext context, String feedback) async {
    print('🔥 DEBUG: Teacher _submitTeacherFeedback() called');
    print('🔥 DEBUG: feedback length: ${feedback.length}');
    print('🔥 DEBUG: feedback content: "$feedback"');

    if (feedback.trim().isEmpty) {
      print('❌ DEBUG: Teacher feedback text is empty');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your feedback')),
      );
      return;
    }

    print('🔥 DEBUG: Closing feedback dialog...');
    // Close dialog first
    Navigator.of(context).pop();
    print('🔥 DEBUG: Feedback dialog closed');

    print('🔥 DEBUG: Showing loading dialog...');
    // Show loading with context that we can track
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) =>
          const Center(child: CircularProgressIndicator()),
    );

    try {
      print('🔥 DEBUG: About to call FeedbackService.sendTeacherFeedback()');
      print('🔥 DEBUG: Trimmed feedback: "${feedback.trim()}"');

      // 🔧 Debug service configuration first
      FeedbackService.debugServiceInfo();

      // 🔥 Use real FeedbackService to send teacher feedback
      final response = await FeedbackService.sendTeacherFeedback(
        feedback: feedback.trim(),
      );

      print('🔥 DEBUG: Got response from Teacher FeedbackService');
      print('🔥 DEBUG: Response type: ${response.runtimeType}');
      print('🔥 DEBUG: Response content: $response');

      // Always close loading dialog first
      try {
        if (Navigator.canPop(context)) {
          Navigator.of(context).pop(); // Close loading
          print('🔥 DEBUG: Closed loading dialog');
        } else {
          print('⚠️ DEBUG: No dialog to close');
        }
      } catch (e) {
        print('⚠️ DEBUG: Could not close loading dialog: $e');
      }

      // Check if widget is still mounted before showing snackbar
      if (mounted) {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Feedback sent to admin successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          print('🔥 DEBUG: Showed teacher success snackbar');
        } catch (e) {
          print('⚠️ DEBUG: Could not show success snackbar: $e');
        }
      } else {
        print('⚠️ DEBUG: Widget not mounted, skipping snackbar');
      }

      print('✅ Teacher feedback response: $response');
    } catch (e) {
      print('❌ DEBUG: Exception caught in teacher feedback submission');
      print('❌ DEBUG: Exception type: ${e.runtimeType}');
      print('❌ DEBUG: Exception message: ${e.toString()}');
      print('❌ DEBUG: Stack trace: ${StackTrace.current}');

      // Always close loading dialog first
      try {
        if (Navigator.canPop(context)) {
          Navigator.of(context).pop(); // Close loading
          print('🔥 DEBUG: Closed loading dialog after teacher error');
        } else {
          print('⚠️ DEBUG: No dialog to close after error');
        }
      } catch (dialogError) {
        print('⚠️ DEBUG: Could not close loading dialog: $dialogError');
      }

      print('🚨 Teacher feedback submission error: $e');

      // Check if widget is still mounted before showing error snackbar
      if (mounted) {
        try {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
          print('🔥 DEBUG: Showed teacher error snackbar');
        } catch (snackError) {
          print('⚠️ DEBUG: Could not show error snackbar: $snackError');
        }
      } else {
        print('⚠️ DEBUG: Widget not mounted, skipping error snackbar');
      }
    }
    print('🔥 DEBUG: _submitTeacherFeedback() method completed');
  }
}
