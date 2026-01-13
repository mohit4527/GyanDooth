import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StudentBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const StudentBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.cardBackground.withValues(alpha: 0.92),
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      showUnselectedLabels: true,
      currentIndex: selectedIndex,
      onTap: onTabSelected,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.video_call), label: 'Live'),
        BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Materials'),
        BottomNavigationBarItem(icon: Icon(Icons.store), label: 'Books'),
        BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Tests'),
      ],
    );
  }
}
