import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/services/session_manager.dart';
import '../../common/CommonFun.dart';
import '../../providers/TeacherProfileProvider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class TeacherProfileScreen extends ConsumerStatefulWidget {
  const TeacherProfileScreen({super.key});

  @override
  ConsumerState<TeacherProfileScreen> createState() =>
      _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends ConsumerState<TeacherProfileScreen> {
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      getApi();
    });
  }

  Future<void> getApi() async {
    final token = await SessionManager.getUserToken();
    ref.read(teacherProvider.notifier).fetchTeacherProfile(token ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final teacherState = ref.watch(teacherProvider);
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                const SectionTitle(
                  icon: Icons.person_outline,
                  title: 'Profile & Settings',
                ),
                const SizedBox(height: 16),

                // Profile Info Card
                // Profile Info Card
                teacherState.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : teacherState.error != null
                    ? Center(child: Text("Error: ${teacherState.error}"))
                    : teacherState.teacher != null
                    ? Column(
                        children: [
                          Text(
                            teacherState.teacher!.name ?? "Unknown",
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            teacherState.teacher!.phone ?? "",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 👇 Expandable Card
                          Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 3,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ..._buildInfoRows(teacherState),
                                  const SizedBox(height: 10),
                                  Center(
                                    child: TextButton.icon(
                                      onPressed: () {
                                        setState(() {
                                          _isExpanded = !_isExpanded;
                                        });
                                      },
                                      icon: Icon(
                                        _isExpanded
                                            ? Icons.keyboard_arrow_up
                                            : Icons.keyboard_arrow_down,
                                      ),
                                      label: Text(
                                        _isExpanded ? "Show Less" : "Show More",
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Center(
                        child: ElevatedButton(
                          onPressed: () async {
                            final token = await SessionManager.getUserToken();
                            ref
                                .read(teacherProvider.notifier)
                                .fetchTeacherProfile(token ?? '');
                          },
                          child: const Text("Load Profile"),
                        ),
                      ),
                const SizedBox(height: 16),

                // Earnings Card
                const SectionTitle(
                  icon: Icons.account_balance_wallet,
                  title: 'Earnings (after 10% fee)',
                ),
                const SizedBox(height: 12),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Earnings',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                '₹12,500',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Icon(
                            Icons.trending_up,
                            color: Colors.white,
                            size: 32,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Settings Options
                // const SectionTitle(icon: Icons.settings, title: 'Settings'),
                // const SizedBox(height: 12),
                // _buildSettingsCard(context),
                // const SizedBox(height: 16),

                // Statistics Card
                const SectionTitle(icon: Icons.analytics, title: 'Statistics'),
                const SizedBox(height: 12),
                _buildStatisticsCard(),
                const SizedBox(height: 16),

                // Logout Button
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.lightGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      onTap: () => handleLogout(context),
                      leading: const Icon(
                        Icons.logout,
                        color: AppColors.danger,
                      ),
                      title: const Text(
                        'Log Out',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 👇 Helper to build expandable InfoRows
  List<Widget> _buildInfoRows(TeacherProfileState teacherState) {
    final t = teacherState.teacher!;
    final List<Widget> allRows = [
      InfoRow("Experience", "${t.exp} years"),
      const Divider(),
      InfoRow("Subjects", t.subjects?.join(", ") ?? "N/A"),
      const Divider(),
      InfoRow("Classes", t.classes?.join(", ") ?? "N/A"),
      const Divider(),
      InfoRow("Board", t.board ?? "N/A"),
      const Divider(),
      InfoRow("Medium", t.medium ?? "N/A"),
      const Divider(),
      InfoRow("Mode", t.mode?.join(", ") ?? "N/A"),
      const Divider(),
      InfoRow("Fee", "₹${t.fee ?? 0}"),
      const Divider(),
      InfoRow("Demo Policy", t.demoPolicy ?? "N/A"),
      const Divider(),
      InfoRow("Verification", t.verification ?? "N/A"),
      const Divider(),
      InfoRow("Earnings", "₹${t.earnings ?? 0}"),
      const Divider(),
      InfoRow("Admin Verified", t.adminVerified == true ? "Yes ✅" : "No ❌"),
      const Divider(),
      InfoRow("Verified", t.isVerified == true ? "Yes ✅" : "No ❌"),
    ];

    // show first 4 only, expand to full
    return _isExpanded ? allRows : allRows.take(7).toList();
  }

  Widget _buildSettingsCard(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.lightGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppColors.defaultShadow],
        ),
        child: Column(
          children: [
            _buildSettingsItem(
              context,
              Icons.edit,
              'Edit Profile',
              'Update your information',
              () {},
            ),
            const Divider(height: 1),
            _buildSettingsItem(
              context,
              Icons.notifications,
              'Notifications',
              'Manage notification preferences',
              () {},
            ),
            const Divider(height: 1),
            _buildSettingsItem(
              context,
              Icons.security,
              'Privacy & Security',
              'Account security settings',
              () {},
            ),
            const Divider(height: 1),
            _buildSettingsItem(
              context,
              Icons.help,
              'Help & Support',
              'Get help and contact support',
              () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
    );
  }

  Widget _buildStatisticsCard() {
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
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('25', 'Total Students'),
                  _buildStatItem('120', 'Classes Taught'),
                  _buildStatItem('4.8', 'Rating'),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('15', 'Active Students'),
                  _buildStatItem('8', 'Subjects'),
                  _buildStatItem('95%', 'Attendance'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class InfoRow extends StatelessWidget {
  final String title;
  final String value;
  const InfoRow(this.title, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}