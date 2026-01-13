import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/teacher_dashboard_model.dart';
import '../services/teacher_dashboard_api_service.dart';

class TeacherDashboardState {
  final bool isLoading;
  final String? error;
  final TeacherDashboard? dashboard;

  TeacherDashboardState({this.isLoading = false, this.error, this.dashboard});

  TeacherDashboardState copyWith({
    bool? isLoading,
    String? error,
    TeacherDashboard? dashboard,
  }) {
    return TeacherDashboardState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      dashboard: dashboard ?? this.dashboard,
    );
  }
}

class TeacherDashboardNotifier extends StateNotifier<TeacherDashboardState> {
  TeacherDashboardNotifier() : super(TeacherDashboardState());

  Future<void> fetchDashboard() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final dashboard = await TeacherDashboardApiService.fetchDashboard();
      state = state.copyWith(isLoading: false, dashboard: dashboard);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void refreshDashboard() {
    fetchDashboard();
  }
}

final teacherDashboardProvider =
    StateNotifierProvider<TeacherDashboardNotifier, TeacherDashboardState>(
      (ref) => TeacherDashboardNotifier(),
    );
