import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/TeacherProfileProvider.dart';
import 'upload_demo_video_screen.dart';
import 'my_materials_screen.dart';

class TeacherProfilePage extends ConsumerStatefulWidget {
  final String token;
  const TeacherProfilePage({super.key, required this.token});

  @override
  ConsumerState<TeacherProfilePage> createState() => _TeacherProfilePageState();
}

class _TeacherProfilePageState extends ConsumerState<TeacherProfilePage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(teacherProvider.notifier).fetchTeacherProfile(widget.token);
    });
  }

  @override
  Widget build(BuildContext context) {
    final teacherState = ref.watch(teacherProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F5),
      appBar: AppBar(
        title: const Text(
          "Teacher Profile",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFE11D48), Color(0xFFF97316)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const UploadDemoVideoScreen(),
                ),
              );
            },
            icon: const Icon(Icons.video_call),
            tooltip: 'Upload Demo Video',
          ),
        ],
      ),
      body: teacherState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : teacherState.error != null
          ? Center(child: Text("Error: ${teacherState.error}"))
          : teacherState.teacher != null
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Profile Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE11D48), Color(0xFFF97316)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.white.withOpacity(0.3),
                          child: Text(
                            teacherState.teacher!.name?[0].toUpperCase() ?? "?",
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          teacherState.teacher!.name ?? "Unknown",
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          teacherState.teacher!.phone ?? "",
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Quick Actions Card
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
                          const Text(
                            "Quick Actions",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFFE11D48),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  context,
                                  'Upload Demo',
                                  Icons.video_call,
                                  'Share your teaching style',
                                  () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const UploadDemoVideoScreen(),
                                      ),
                                    );
                                  },
                                  const Color(0xFFE11D48),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildActionButton(
                                  context,
                                  'My Materials',
                                  Icons.library_books,
                                  'Manage study content',
                                  () {
                                    // Navigate to materials screen
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const MyMaterialsScreen(),
                                      ),
                                    );
                                  },
                                  const Color(0xFFF97316),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Profile Information Card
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
                          const Text(
                            "Profile Information",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFFE11D48),
                            ),
                          ),
                          const SizedBox(height: 16),
                          InfoRow(
                            "Experience",
                            "${teacherState.teacher!.exp} years",
                          ),
                          const Divider(),
                          InfoRow(
                            "Subjects",
                            teacherState.teacher!.subjects?.join(", ") ?? "N/A",
                          ),
                          const Divider(),
                          InfoRow(
                            "Classes",
                            teacherState.teacher!.classes?.join(", ") ?? "N/A",
                          ),
                          const Divider(),
                          InfoRow(
                            "Board",
                            teacherState.teacher?.board ?? "N/A",
                          ),
                          const Divider(),
                          InfoRow(
                            "Medium",
                            teacherState.teacher!.medium ?? "N/A",
                          ),
                          const Divider(),
                          InfoRow(
                            "Mode",
                            teacherState.teacher!.mode?.join(", ") ?? "N/A",
                          ),
                          const Divider(),
                          InfoRow("Fee", "₹${teacherState.teacher!.fee ?? 0}"),
                          const Divider(),
                          InfoRow(
                            "Demo Policy",
                            teacherState.teacher!.demoPolicy ?? "N/A",
                          ),
                          const Divider(),
                          InfoRow(
                            "Verification",
                            teacherState.teacher!.verification ?? "N/A",
                          ),
                          const Divider(),
                          InfoRow(
                            "Earnings",
                            "₹${teacherState.teacher!.earnings ?? 0}",
                          ),
                          const Divider(),
                          InfoRow(
                            "Admin Verified",
                            teacherState.teacher!.adminVerified == true
                                ? "Yes ✅"
                                : "No ❌",
                          ),
                          const Divider(),
                          InfoRow(
                            "Verified",
                            teacherState.teacher!.isVerified == true
                                ? "Yes ✅"
                                : "No ❌",
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Profile not loaded',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () {
                      ref
                          .read(teacherProvider.notifier)
                          .fetchTeacherProfile(widget.token);
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text("Load Profile"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE11D48),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String title,
    IconData icon,
    String subtitle,
    VoidCallback onTap,
    Color color,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey[600], fontSize: 11),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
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
