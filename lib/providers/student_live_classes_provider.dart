import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/student_live_classes_model.dart';
import '../services/student_live_classes_api_service.dart';

class StudentLiveClassesState {
  final bool isLoading;
  final String? error;
  final StudentLiveClassesResponse? liveClassesResponse;

  StudentLiveClassesState({
    this.isLoading = false,
    this.error,
    this.liveClassesResponse,
  });

  StudentLiveClassesState copyWith({
    bool? isLoading,
    String? error,
    StudentLiveClassesResponse? liveClassesResponse,
  }) {
    return StudentLiveClassesState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      liveClassesResponse: liveClassesResponse ?? this.liveClassesResponse,
    );
  }
}

class StudentLiveClassesNotifier
    extends StateNotifier<StudentLiveClassesState> {
  StudentLiveClassesNotifier() : super(StudentLiveClassesState());

  Future<void> fetchStudentLiveClasses() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response =
          await StudentLiveClassesApiService.fetchStudentLiveClasses();

      print(
        'Student provider: Loaded ${response.liveClasses.length} classes',
      ); // Debug

      // Check for new classes
      final previousCount = state.liveClassesResponse?.liveClasses.length ?? 0;
      final newCount = response.liveClasses.length;

      if (previousCount > 0 && newCount > previousCount) {
        print(
          '🎉 New live classes detected! Previous: $previousCount, New: $newCount',
        );
      }

      state = state.copyWith(isLoading: false, liveClassesResponse: response);
    } catch (e) {
      print('Student provider error: $e'); // Debug
      String errorMessage = 'Failed to load live classes';

      if (e.toString().contains('Authentication token not found')) {
        errorMessage = 'Please login again';
      } else if (e.toString().contains('No route to host') ||
          e.toString().contains('Connection failed')) {
        errorMessage = 'No internet connection';
      } else if (e.toString().contains('timeout')) {
        errorMessage = 'Connection timeout. Please try again';
      }

      state = state.copyWith(isLoading: false, error: errorMessage);
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void refreshStudentLiveClasses() {
    print('🔄 Refreshing student live classes...');
    fetchStudentLiveClasses();
  }

  // Force fresh data fetch (useful for real-time updates)
  Future<void> forceFreshFetch() async {
    print('⚡ Force fetching fresh student live classes data');
    state = state.copyWith(isLoading: true, error: null);

    // Small delay to avoid rapid successive calls
    await Future.delayed(const Duration(milliseconds: 500));

    try {
      final response =
          await StudentLiveClassesApiService.fetchStudentLiveClasses();

      print('⚡ Force fetch completed: ${response.liveClasses.length} classes');

      state = state.copyWith(isLoading: false, liveClassesResponse: response);
    } catch (e) {
      print('⚡ Force fetch error: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final studentLiveClassesProvider =
    StateNotifierProvider<StudentLiveClassesNotifier, StudentLiveClassesState>(
      (ref) => StudentLiveClassesNotifier(),
    );
