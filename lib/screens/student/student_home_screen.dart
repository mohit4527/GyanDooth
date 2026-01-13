// lib/screens/student/student_home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/providers/freelance_classroomprovider.dart';
import 'package:gyan_dooth/providers/locationprovider.dart';
import 'package:gyan_dooth/providers/tutionprovider.dart';
import 'package:gyan_dooth/providers/public_teachers_provider.dart';
import 'package:gyan_dooth/providers/booked_teachers_provider.dart';
import 'package:gyan_dooth/screens/student/freelanceclassroomscrren.dart';
import 'package:gyan_dooth/services/locationservice.dart';
import 'package:gyan_dooth/widgets/freelanceclassroomcardwidget.dart';
import 'package:gyan_dooth/widgets/tutioncardwidget.dart';
import 'package:gyan_dooth/widgets/public_teacher_card.dart';
import '../../common/CommonFun.dart';
import '../../models/TutionBatch.dart';
import '../../providers/StudentProfileProvider.dart';
import '../../providers/TeacherDemoProvider.dart';
import '../../providers/notice_provider.dart';
import '../../providers/student_class_provider.dart';
import '../../widgets/NoticeCard.dart';
import '../../widgets/student_bottom_nav.dart';
import '../../theme/app_theme.dart';
import '../../providers/teachers_provider.dart';
import '../../models/teacher_model.dart' as api_models;
import '../../services/session_manager.dart';
import '../VideoPlayerScreen.dart';

import 'BookMarketScreen.dart';
import 'MaterialsScreen.dart';
import 'SeeAllNoticeScreen.dart';
import 'StudentProfileScreen.dart';
import 'SuggestedTeacherScreen.dart';
import 'TestScreen.dart';
import 'my_teachers_screen.dart';
import 'student_bookings_screen.dart';
import 'live_youtube_classes_screen.dart';
import 'student_track_record_screen.dart';
import 'student_analytics_track_screen.dart';

class StudentHomeScreen extends ConsumerStatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  ConsumerState<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends ConsumerState<StudentHomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    StudentHomeTab(),
    FreelanceClassroomsScreen(),
    StudyMaterialsScreen(),
    BookMarketScreen(),
    TestsScreen(),
  ];

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F5),
      body: _screens[_selectedIndex],
      bottomNavigationBar: StudentBottomNav(
        selectedIndex: _selectedIndex,
        onTabSelected: _onTabSelected,
      ),
    );
  }
}

class StudentHomeTab extends ConsumerStatefulWidget {
  const StudentHomeTab({super.key});

  @override
  ConsumerState<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends ConsumerState<StudentHomeTab> {
  String selectedClass = "All";
  String selectedMedium = "All";

  final List<TuitionBatch> allBatches = [
    TuitionBatch(
      title: "Class 10 Math Sprint",
      className: "Class 10",
      medium: "English",
      seats: 30,
      mentors: ["Anika Das • Mathematics", "Rahul Roy • Doubt Mentor"],
    ),
    TuitionBatch(
      title: "Class 10 Science Booster",
      className: "Class 10",
      medium: "Assamese",
      seats: 35,
      mentors: ["Partha Bora • Physics", "Ritu Hazarika • Chemistry"],
    ),
    TuitionBatch(
      title: "Class 9 English Mastery",
      className: "Class 9",
      medium: "English",
      seats: 25,
      mentors: ["Sneha Singh • English"],
    ),
  ];

  List<TuitionBatch> filteredBatches = [];

  @override
  void initState() {
    super.initState();
    filteredBatches = allBatches;
    // Use Future.microtask to avoid modifying provider during build
    Future.microtask(() {
      _initializeLocation();
      getApi();
    });
  }

  void applyFilter() {
    setState(() {
      filteredBatches = allBatches.where((batch) {
        final matchesClass =
            selectedClass == "All" || batch.className == selectedClass;
        final matchesMedium =
            selectedMedium == "All" || batch.medium == selectedMedium;
        return matchesClass && matchesMedium;
      }).toList();
    });
  }

  Future<void> _initializeLocation() async {
    try {
      print('📍 Initializing location...');

      // Fix: Delay location fetch to avoid modifying provider during build
      Future.microtask(() async {
        await ref.read(locationProvider.notifier).getCurrentLocation();

        final locationState = ref.read(locationProvider);

        if (locationState.latitude != null && locationState.longitude != null) {
          print(
            '✅ Location obtained: ${locationState.latitude}, ${locationState.longitude}',
          );
        } else if (locationState.error != null) {
          print('⚠️ Location error: ${locationState.error}');
          // Show snackbar to user
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(locationState.error!),
                action: SnackBarAction(
                  label: 'Settings',
                  onPressed: () => LocationService.openAppSettings(),
                ),
              ),
            );
          }
        }
      });
    } catch (e) {
      print('❌ Error initializing location: $e');
    }
  }

  void getApi() async {
    final token = await SessionManager.getUserToken() ?? '';
    final student = ref.read(studentProvider).student;

    // Keep existing API calls
    await ref.read(studentProvider.notifier).fetchStudentProfile(token);
    ref
        .read(noticeProvider.notifier)
        .fetchNotices(
          boardId: "6878f13384242013f84a0ecc",
          classId: "68bff8933bdeed4047854576",
        );
    ref.read(freelanceClassroomProvider.notifier).fetchClassrooms();

    // 🆕 Fetch public teachers (offline/home tuition)
    ref.read(publicTeachersProvider.notifier).fetchPublicTeachers();

    // 🔥 NEW: Fetch booked teachers to enable "Already Booked" badge
    ref.read(bookedTeachersProvider.notifier).fetchBookedTeachers();

    final locationState = ref.read(locationProvider);
    final studentLat = locationState.latitude;
    final studentLng = locationState.longitude;
    if (studentLat != null && studentLng != null) {
      print('📍 Fetching tuitions with location: $studentLat, $studentLng');
      await ref
          .read(tuitionProvider.notifier)
          .fetchTuitions(
            studentLat: studentLat,
            studentLng: studentLng,
            radius: 10.0,
          );
    } else {
      print('⚠️ Location not available, fetching all tuitions');
      await ref.read(tuitionProvider.notifier).fetchTuitions();
    }
    // 🆕 NEW: Fetch tuitions (offline teachers)
  }

  @override
  Widget build(BuildContext context) {
    final tuitions = ref.watch(tuitionProvider);
    final isLoadingTuitions = tuitions.isLoading;
    final tuitionsError = tuitions.error;
    final tuitionList = tuitions.tuitions;
    final studentState = ref.watch(studentProvider);
    final offlineTeachers = ref.watch(offlineTeachersProvider);
    final isLoadingTeachers = ref.watch(teachersLoadingProvider);
    final teachersError = ref.watch(teachersErrorProvider);
    final noticeState = ref.watch(noticeProvider);

    // 🆕 Watch public teachers (offline/home tuition)
    final publicTeachers = ref.watch(publicTeachersListProvider);
    final isLoadingPublicTeachers = ref.watch(publicTeachersLoadingProvider);
    final publicTeachersError = ref.watch(publicTeachersErrorProvider);

    // Watch freelance classrooms (replacing online teachers)
    final freelanceClassrooms = ref.watch(allFreelanceClassroomsProvider);
    final isLoadingFreelance = ref.watch(freelanceClassroomLoadingProvider);
    final freelanceError = ref.watch(freelanceClassroomErrorProvider);
    final locationState = ref.watch(locationProvider);
    void showLocationDialog() {
      final locationState = ref.read(locationProvider);

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                locationState.latitude != null
                    ? Icons.location_on
                    : Icons.location_off,
                color: locationState.latitude != null
                    ? Colors.green
                    : Colors.red,
              ),
              const SizedBox(width: 8),
              const Text('Location Status'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (locationState.latitude != null) ...[
                const Text(
                  'Location is enabled ✅',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 12),
                Text('Latitude: ${locationState.latitude!.toStringAsFixed(6)}'),
                Text(
                  'Longitude: ${locationState.longitude!.toStringAsFixed(6)}',
                ),
                if (locationState.address != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Address: ${locationState.address}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ] else ...[
                const Text(
                  'Location is disabled ⚠️',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Enable location to find teachers near you within 10km radius.',
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ],
          ),
          actions: [
            if (locationState.latitude == null)
              TextButton(
                onPressed: () => LocationService.openAppSettings(),
                child: const Text('Settings'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            if (locationState.latitude == null)
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await ref
                      .read(locationProvider.notifier)
                      .getCurrentLocation();
                  getApi();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Enable Now'),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Student Home',
          style: TextStyle(color: AppColors.cardBackground),
        ),
        actions: [
          IconButton(
            onPressed: () => showLocationDialog(),
            icon: Icon(
              locationState.latitude != null
                  ? Icons.location_on
                  : Icons.location_off,
              color: locationState.latitude != null
                  ? Colors.greenAccent
                  : Colors.white70,
            ),
            tooltip: locationState.latitude != null
                ? 'Location enabled'
                : 'Enable location',
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search, color: AppColors.cardBackground),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications,
              color: AppColors.cardBackground,
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'logout') {
                await handleLogout(context);
              } else if (value == 'bookings') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const StudentBookingsScreen(),
                  ),
                );
              } else if (value == 'profile') {
                final token = await SessionManager.getUserToken() ?? '';
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentProfilePage(token: token),
                  ),
                );
              } else if (value == 'teachers') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => MyTeachersScreen()),
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person, color: AppColors.primary),
                    SizedBox(width: 12),
                    Text('Profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'bookings',
                child: Row(
                  children: [
                    Icon(Icons.book_online, color: AppColors.primary),
                    SizedBox(width: 12),
                    Text('My Bookings'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'teachers',
                child: Row(
                  children: [
                    Icon(Icons.school, color: AppColors.primary),
                    SizedBox(width: 12),
                    Text('Assign Teachers'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 12),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
            icon: const Icon(Icons.person, color: AppColors.cardBackground),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(teachersProvider.notifier).refresh();
          await ref
              .read(publicTeachersProvider.notifier)
              .refresh(); // 🆕 Refresh public teachers
          await ref.read(tuitionProvider.notifier).fetchTuitions(); // ✅ Added
          final locationState = ref.read(locationProvider);
          final studentLat = locationState.latitude;
          final studentLng = locationState.longitude;
          if (studentLat != null && studentLng != null) {
            await ref
                .read(tuitionProvider.notifier)
                .fetchTuitions(
                  studentLat: studentLat,
                  studentLng: studentLng,
                  radius: 10.0,
                );
          } else {
            await ref.read(tuitionProvider.notifier).fetchTuitions();
          }
          await ref.read(freelanceClassroomProvider.notifier).refresh();
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (locationState.latitude == null) ...[
                Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  color: Colors.orange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.location_off, color: Colors.orange.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Location Disabled',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange.shade900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Enable location to find nearby teachers',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(locationProvider.notifier)
                                .getCurrentLocation();
                            // Refresh tuitions after getting location
                            getApi();
                          },
                          child: const Text('Enable'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // Top Card with Gradient
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Chip(
                              label: Text("Student / Parent"),
                              backgroundColor: AppColors.primaryLight,
                              labelStyle: TextStyle(
                                color: AppColors.cardBackground,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Hello, ${studentState.student?.name ?? ''} 👋',
                              style: const TextStyle(
                                color: AppColors.textSecondPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Class: ${studentState.student?.studentClass}  •  ${studentState.student?.board}',
                              style: TextStyle(
                                color: AppColors.textSecondPrimary,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            Icon(
                              Icons.wallet,
                              color: AppColors.textSecondPrimary,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Budget: ₹${studentState.student?.budget}',
                              style: TextStyle(
                                color: AppColors.textSecondPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Notice Board
              sectionHeader(Icons.campaign, "Notice Board", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SeeAllNoticeScreen(),
                  ),
                );
              }),
              const SizedBox(height: 8),
              if (noticeState.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (noticeState.error != null)
                Text(
                  "Error: ${noticeState.error}",
                  style: const TextStyle(color: Colors.red),
                )
              else if (noticeState.notices.isEmpty)
                const Text(
                  "No notices available",
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else
                ...noticeState.notices
                    .take(4)
                    .map((notice) => NoticeCard(notice: notice)),

              const SizedBox(height: 20),

              // YouTube Live Classes Section
              sectionHeader(Icons.live_tv, "🎥 Live YouTube Classes", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LiveYouTubeClassesScreen(),
                  ),
                );
              }),
              const SizedBox(height: 8),
              _buildYouTubeLiveClassesPreview(),

              const SizedBox(height: 20),

              // 🆕 REPLACED: Freelance Live Classes (was Suggested Teachers Online)
              sectionHeader(
                Icons.video_library,
                "🎓 Suggested Teachers (Online)",
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FreelanceClassroomsScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              if (isLoadingFreelance)
                const Center(child: CircularProgressIndicator())
              else if (freelanceError != null)
                ErrorWidget(
                  error: freelanceError,
                  onRetry: () => ref
                      .read(freelanceClassroomProvider.notifier)
                      .fetchClassrooms(),
                )
              else if (freelanceClassrooms.isEmpty)
                const NoTeachersWidget(
                  message: "No live classes available at the moment",
                )
              else
                ...freelanceClassrooms
                    .take(4)
                    .map(
                      (classroom) =>
                          FreelanceTeacherCarda(classroom: classroom),
                    ),

              const SizedBox(height: 20),

              // Suggested Teachers Offline (🆕 Using Public Teachers API)
              sectionHeader(
                Icons.people_alt,
                "📍 Offline Home Tuition Teachers",
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const SuggestedTeacherScreen(teacherType: 'offline'),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),

              if (isLoadingPublicTeachers && publicTeachers.isEmpty)
                const Center(child: CircularProgressIndicator())
              else if (publicTeachersError != null && publicTeachers.isEmpty)
                ErrorWidget(
                  error: publicTeachersError,
                  onRetry: () =>
                      ref.read(publicTeachersProvider.notifier).refresh(),
                )
              else if (publicTeachers.isEmpty)
                const NoTeachersWidget(
                  message: "📍 No offline teachers available at the moment",
                )
              else
                ...publicTeachers
                    .take(4)
                    .map(
                      (teacher) => PublicTeacherCard(
                        teacher: teacher,
                        onBookDemo: () {
                          // Handle book demo
                        },
                      ),
                    ),

              const SizedBox(height: 20),
              // Explore Section
              sectionHeader(Icons.explore, "Explore", () {}),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ExploreCard(
                      title: "Track",
                      subtitle: "Attendance • Fee Status • Progress",
                      icon: Icons.track_changes,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const StudentAnalyticsTrackScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ExploreCard(
                      title: "Scheduled Class",
                      subtitle: "Videos • PDFs • Resources",
                      icon: Icons.menu_book,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const FreelanceClassroomsScreen(),
                          ),
                        );
                        ref.read(studentClassProvider.notifier).fetchClasses();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYouTubeLiveClassesPreview() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 360;

        return SizedBox(
          height: isSmallScreen ? 120 : 130,
          child: Card(
            elevation: 3,
            margin: EdgeInsets.symmetric(horizontal: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.red[400]!, Colors.red[600]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: EdgeInsets.all(isSmallScreen ? 8 : 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'LIVE NOW',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isSmallScreen ? 9 : 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isSmallScreen ? 2 : 4),
                          Text(
                            '📺 YouTube Live Classes',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isSmallScreen ? 13 : 14,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Join live classes from teachers',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: isSmallScreen ? 9 : 10,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: isSmallScreen ? 4 : 6),
                          SizedBox(
                            height: isSmallScreen ? 22 : 26,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const LiveYouTubeClassesScreen(),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.red[600],
                                padding: EdgeInsets.symmetric(
                                  horizontal: isSmallScreen ? 6 : 8,
                                  vertical: 2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              icon: Icon(
                                Icons.play_circle_fill,
                                size: isSmallScreen ? 12 : 14,
                              ),
                              label: Text(
                                'Join Live Classes',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 8 : 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: isSmallScreen ? 45 : 55,
                      height: isSmallScreen ? 45 : 55,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: isSmallScreen ? 24 : 28,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Widget sectionHeader(IconData icon, String title, VoidCallback ontap) {
  return Row(
    children: [
      Icon(icon, color: AppColors.primary),
      const SizedBox(width: 8),
      Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: AppColors.primary,
        ),
      ),
      const Spacer(),
      TextButton(onPressed: ontap, child: const Text("See All")),
    ],
  );
}

class ExploreCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const ExploreCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          decoration: BoxDecoration(
            gradient: AppColors.lightGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Icon(icon, size: 32, color: AppColors.primary),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ApiTeacherCard extends StatelessWidget {
  final api_models.Teacher teacher;
  const ApiTeacherCard({super.key, required this.teacher});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.accentLight,
          child: Text(
            teacher.name.isNotEmpty ? teacher.name[0].toUpperCase() : 'T',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          "${teacher.name} • ${teacher.exp} yrs exp",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("${teacher.subjectsString} • ₹${teacher.fee}/month"),
            Text(
              "${teacher.board.name} • ${teacher.medium} • ${teacher.modeString}",
            ),
            Text("Classes: ${teacher.classesString}"),
          ],
        ),
        trailing: ElevatedButton(
          onPressed: () {
            _showTeacherDetails(context, teacher);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text("View"),
        ),
      ),
    );
  }

  void _showTeacherDetails(BuildContext context, api_models.Teacher teacher) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => TeacherDetailsSheet(teacher: teacher),
    );
  }
}

class TeacherDetailsSheet extends ConsumerWidget {
  final api_models.Teacher teacher;
  const TeacherDetailsSheet({super.key, required this.teacher});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demoState = ref.watch(teacherDemoProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(teacherDemoProvider.notifier).fetchTeacherDemos(teacher.id);
    });

    return Container(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.accentLight,
                  child: Text(
                    teacher.name.isNotEmpty
                        ? teacher.name[0].toUpperCase()
                        : 'T',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        teacher.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "${teacher.exp} years experience",
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildDetailRow("Subjects", teacher.subjectsString),
            _buildDetailRow("Classes", teacher.classesString),
            _buildDetailRow("Board", teacher.board.name),
            _buildDetailRow("Medium", teacher.medium),
            _buildDetailRow("Mode", teacher.modeString),
            _buildDetailRow("Monthly Fee", "₹${teacher.fee}"),
            const SizedBox(height: 20),
            const Text(
              "Demo Videos",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            demoState.error != null
                ? Text("Error: ${demoState.error}")
                : demoState.demos.isEmpty
                ? const Text("No demos available")
                : SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: demoState.demos.length,
                      itemBuilder: (context, index) {
                        final demo = demoState.demos[index];
                        return Container(
                          width: 250,
                          margin: const EdgeInsets.only(right: 12),
                          child: Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    demo.title ?? "",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    demo.description ?? "",
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(demo.duration ?? ""),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.play_circle_fill,
                                          color: AppColors.primary,
                                        ),
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => VideoPlayerScreen(
                                                videoUrl:
                                                    "https://tourpicker.sohail.codes${demo.videoUrl}",
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      // Navigator.push(
                      //   context,
                      //   MaterialPageRoute(
                      //     builder: (context) =>
                      //         BookingFormScreen(),
                      //   ),
                      // );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textPrimary,
                    ),
                    child: const Text("Book Demo"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                    ),
                    child: const Text("Message"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              "$label:",
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// Error Widget for API failures
class ErrorWidget extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const ErrorWidget({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 8),
            Text(
              "Failed to load teachers",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              error.length > 100 ? "${error.substring(0, 100)}..." : error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// No Teachers Widget
class NoTeachersWidget extends StatelessWidget {
  final String message;
  const NoTeachersWidget({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(
              Icons.person_search,
              color: AppColors.textSecondary,
              size: 48,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------- Placeholder Tabs -----------------
class LiveTab extends StatelessWidget {
  const LiveTab({super.key});
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('Live Classes Tab', style: TextStyle(fontSize: 18)),
    );
  }
}
