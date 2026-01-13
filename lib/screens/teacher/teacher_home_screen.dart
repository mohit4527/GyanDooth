import 'package:flutter/material.dart';
import 'package:gyan_dooth/screens/teacher/TeacherProfileScreen.dart';
import 'package:gyan_dooth/services/session_manager.dart';
import '../../theme/app_theme.dart';
import '../../widgets/teacher_bottom_nav.dart';
import 'teacher_dashboard_screen.dart';
import 'teacher_requests_screen.dart';
import 'teacher_host_live_screen.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _selectedIndex = 0;
  String _token = '';

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    final token =
                                          await SessionManager.getUserToken() ??
                                          '';
    setState(() {
      _token = token;
    });
  }

  List<Widget> get _screens => [
        const TeacherDashboardScreen(),
        const TeacherRequestsScreen(),
        const TeacherHostLiveScreen(),
        TeacherProfilePage(token: _token),
      ];

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: _screens[_selectedIndex],
      bottomNavigationBar: TeacherBottomNav(
        selectedIndex: _selectedIndex,
        onTabSelected: _onTabSelected,
      ),
    );
  }
}