import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/dashboard_model.dart';
import '../services/dashboard_api_service.dart';

class DashboardState {
  final bool isLoading;
  final String? error;
  final StudentDashboard? dashboard;

  DashboardState({this.isLoading = false, this.error, this.dashboard});

  DashboardState copyWith({
    bool? isLoading,
    String? error,
    StudentDashboard? dashboard,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      dashboard: dashboard ?? this.dashboard,
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  DashboardNotifier() : super(DashboardState());

  Future<void> fetchDashboard() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final dashboard = await DashboardApiService.fetchDashboard();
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

final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>(
      (ref) => DashboardNotifier(),
    );
