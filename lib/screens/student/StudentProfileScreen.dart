import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/screens/contactus.dart';
import 'package:gyan_dooth/screens/student/my_teachers_screen.dart';
import 'package:gyan_dooth/screens/termsandconditions.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/StudentProfileProvider.dart';
import 'StudentProfileUpdatePage.dart';

class StudentProfilePage extends ConsumerStatefulWidget {
  final String token;
  const StudentProfilePage({super.key, required this.token});

  @override
  ConsumerState<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends ConsumerState<StudentProfilePage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(studentProvider.notifier).fetchStudentProfile(widget.token);
    });
  }

  @override
  Widget build(BuildContext context) {
    final studentState = ref.watch(studentProvider);

    return PopScope(
      canPop: true,
      onPopInvoked: (bool didPop) {
        if (didPop) {
          return;
        }
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          title: const Text("Student Profile"),
          centerTitle: true,
          elevation: 0,
          actions: [
            if (studentState.student != null)
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          StudentProfileEditPage(token: widget.token),
                    ),
                  );
                },
              ),
          ],
        ),
        body: studentState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : studentState.error != null
            ? Center(child: Text("Error: ${studentState.error}"))
            : studentState.student != null
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Student Profile Section
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.blue.shade100,
                      child: Text(
                        studentState.student!.name != null &&
                                studentState.student!.name!.isNotEmpty
                            ? studentState.student!.name![0].toUpperCase()
                            : "?",
                        style: const TextStyle(
                          fontSize: 40,
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      studentState.student!.name ?? "Unknown",
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      studentState.student!.phone ?? "",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            ProfileItem(
                              icon: Icons.book,
                              title: "Class",
                              value:
                                  studentState.student!.studentClass ?? "N/A",
                            ),
                            const Divider(),
                            ProfileItem(
                              icon: Icons.school,
                              title: "Board",
                              value: studentState.student!.board ?? "N/A",
                            ),
                            const Divider(),
                            ProfileItem(
                              icon: Icons.translate,
                              title: "Medium",
                              value: studentState.student!.medium ?? "N/A",
                            ),
                            const Divider(),
                            ProfileItem(
                              icon: Icons.settings,
                              title: "Preference",
                              value: studentState.student!.pref ?? "N/A",
                            ),
                            const Divider(),
                            ProfileItem(
                              icon: Icons.account_balance_wallet,
                              title: "Budget",
                              value:
                                  studentState.student!.budget?.toString() ??
                                  "N/A",
                            ),
                            const Divider(),
                            // Updated Address Item with proper text wrapping
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    color: Colors.blue,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    "Address",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      studentState.student!.address ?? "N/A",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey.shade700,
                                        fontWeight: FontWeight.w400,
                                      ),
                                      textAlign: TextAlign.end,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(),
                            ProfileItem(
                              icon: Icons.check_circle,
                              title: "Verified",
                              value: studentState.student!.isVerified == true
                                  ? "Yes ✅"
                                  : "No ❌",
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // My Teachers Card - NEW
                    _buildSettingsCard(
                      context,
                      icon: Icons.school,
                      iconColor: Colors.green,
                      iconBgColor: Colors.green.shade50,
                      title: "My Teachers",
                      subtitle: "View your booked teachers",
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MyTeachersScreen(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    // Share App Card
                    _buildSettingsCard(
                      context,
                      icon: Icons.share,
                      iconColor: Colors.blue,
                      iconBgColor: Colors.blue.shade50,
                      title: "Share App",
                      subtitle: "Invite your friends",
                      onTap: () {
                        Share.share(
                          'Check out Gyan Dooth app! Download now.',
                          subject: 'Gyan Dooth App',
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    // Terms & Conditions Card - Updated with navigation
                    _buildSettingsCard(
                      context,
                      icon: Icons.description,
                      iconColor: Colors.indigo,
                      iconBgColor: Colors.indigo.shade50,
                      title: "Terms & Conditions",
                      subtitle: "Read our terms",
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TermsAndConditionsPage(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    // Contact Us Card - Updated with navigation
                    _buildSettingsCard(
                      context,
                      icon: Icons.help_outline,
                      iconColor: Colors.red,
                      iconBgColor: Colors.red.shade50,
                      title: "Contact Us",
                      subtitle: "Get help and support",
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ContactUsPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              )
            : Center(
                child: ElevatedButton(
                  onPressed: () {
                    ref
                        .read(studentProvider.notifier)
                        .fetchStudentProfile(widget.token);
                  },
                  child: const Text("Load Profile"),
                ),
              ),
      ),
    );
  }

  Widget _buildSettingsCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const ProfileItem({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 24),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
