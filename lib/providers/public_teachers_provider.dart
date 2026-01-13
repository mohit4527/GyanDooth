import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/teacher_model.dart';
import '../services/public_teachers_api_service.dart';

// State for public teachers
class PublicTeachersState {
  final List<Teacher> teachers;
  final bool isLoading;
  final String? error;

  PublicTeachersState({
    this.teachers = const [],
    this.isLoading = false,
    this.error,
  });

  PublicTeachersState copyWith({
    List<Teacher>? teachers,
    bool? isLoading,
    String? error,
  }) {
    return PublicTeachersState(
      teachers: teachers ?? this.teachers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// StateNotifier for public teachers
class PublicTeachersNotifier extends StateNotifier<PublicTeachersState> {
  PublicTeachersNotifier() : super(PublicTeachersState());

  // Fetch public teachers
  Future<void> fetchPublicTeachers() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('🔍 Fetching public teachers...');
      final response = await PublicTeachersApiService.fetchPublicTeachers();

      print('✅ Got ${response.teachers.length} public teachers');

      state = state.copyWith(teachers: response.teachers, isLoading: false);
    } catch (e) {
      print('❌ Error fetching public teachers: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Refresh
  Future<void> refresh() async {
    await fetchPublicTeachers();
  }
}

// Provider
final publicTeachersProvider =
    StateNotifierProvider<PublicTeachersNotifier, PublicTeachersState>(
      (ref) => PublicTeachersNotifier(),
    );

// Convenience providers
final publicTeachersListProvider = Provider<List<Teacher>>((ref) {
  return ref.watch(publicTeachersProvider).teachers;
});

final publicTeachersLoadingProvider = Provider<bool>((ref) {
  return ref.watch(publicTeachersProvider).isLoading;
});

final publicTeachersErrorProvider = Provider<String?>((ref) {
  return ref.watch(publicTeachersProvider).error;
});
