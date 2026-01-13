import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/models/teacher_model.dart';
import 'package:gyan_dooth/services/teacher_api_service.dart';

// State for teachers data
class TeachersState {
  final List<Teacher> onlineTeachers;
  final List<Teacher> offlineTeachers;
  final bool isLoading;
  final String? error;

  TeachersState({
    this.onlineTeachers = const [],
    this.offlineTeachers = const [],
    this.isLoading = false,
    this.error,
  });

  TeachersState copyWith({
    List<Teacher>? onlineTeachers,
    List<Teacher>? offlineTeachers,
    bool? isLoading,
    String? error,
  }) {
    return TeachersState(
      onlineTeachers: onlineTeachers ?? this.onlineTeachers,
      offlineTeachers: offlineTeachers ?? this.offlineTeachers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// StateNotifier for managing teachers state
class TeachersNotifier extends StateNotifier<TeachersState> {
  TeachersNotifier() : super(TeachersState());

  // Fetch all teachers and separate by mode (with location-based filtering for offline)
  Future<void> fetchTeachers() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      // Use new location-based API for better offline teacher filtering
      final teachersData =
          await TeacherApiService.fetchAllTeachersWithLocation();

      state = state.copyWith(
        onlineTeachers: teachersData['online'] ?? [],
        offlineTeachers:
            teachersData['offline'] ?? [], // Only nearby teachers (10km)
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Fetch only online teachers
  Future<void> fetchOnlineTeachers() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await TeacherApiService.fetchTeachersByMode('Online');

      state = state.copyWith(
        onlineTeachers: response.teachers,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Fetch only offline teachers (nearby within 10km)
  Future<void> fetchOfflineTeachers() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      // Use location-based API to get only nearby offline teachers
      final response = await TeacherApiService.fetchNearbyOfflineTeachers();

      state = state.copyWith(
        offlineTeachers: response.teachers,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Refresh all data
  Future<void> refresh() async {
    await fetchTeachers();
  }
}

// Provider for teachers state
final teachersProvider = StateNotifierProvider<TeachersNotifier, TeachersState>(
  (ref) {
    return TeachersNotifier();
  },
);

// Convenience providers for specific data
final onlineTeachersProvider = Provider<List<Teacher>>((ref) {
  return ref.watch(teachersProvider).onlineTeachers;
});

final offlineTeachersProvider = Provider<List<Teacher>>((ref) {
  return ref.watch(teachersProvider).offlineTeachers;
});

final teachersLoadingProvider = Provider<bool>((ref) {
  return ref.watch(teachersProvider).isLoading;
});

final teachersErrorProvider = Provider<String?>((ref) {
  return ref.watch(teachersProvider).error;
});
