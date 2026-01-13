// lib/providers/freelance_classroom_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/models/freelanceclassroom_model.dart';
import 'package:gyan_dooth/services/freelance_api_services.dart';

// State for freelance classrooms
class FreelanceClassroomState {
  final List<FreelanceClassroom> classrooms;
  final bool isLoading;
  final String? error;

  FreelanceClassroomState({
    this.classrooms = const [],
    this.isLoading = false,
    this.error,
  });

  FreelanceClassroomState copyWith({
    List<FreelanceClassroom>? classrooms,
    bool? isLoading,
    String? error,
  }) {
    return FreelanceClassroomState(
      classrooms: classrooms ?? this.classrooms,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// StateNotifier for managing freelance classrooms
class FreelanceClassroomNotifier extends StateNotifier<FreelanceClassroomState> {
  FreelanceClassroomNotifier() : super(FreelanceClassroomState());

  // Fetch all classrooms
  Future<void> fetchClassrooms() async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await FreelanceClassroomService.getAllClassrooms();
      
      if (response['success'] == true && response['classrooms'] != null) {
        final classroomsList = (response['classrooms'] as List)
            .map((json) => FreelanceClassroom.fromJson(json))
            .toList();
        
        state = state.copyWith(
          classrooms: classroomsList,
          isLoading: false,
        );
        
        print('✅ Loaded ${classroomsList.length} freelance classrooms');
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'No classrooms found',
        );
      }
    } catch (e) {
      print('❌ Error in fetchClassrooms: $e');
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  // Refresh classrooms
  Future<void> refresh() async {
    await fetchClassrooms();
  }

  // Filter by status
  List<FreelanceClassroom> getByStatus(String status) {
    return state.classrooms.where((c) => c.status == status).toList();
  }

  // Filter by subject
  List<FreelanceClassroom> getBySubject(String subject) {
    return state.classrooms.where((c) => c.subject == subject).toList();
  }
}

// Main provider
final freelanceClassroomProvider = 
    StateNotifierProvider<FreelanceClassroomNotifier, FreelanceClassroomState>(
  (ref) => FreelanceClassroomNotifier(),
);

// Convenience providers
final allFreelanceClassroomsProvider = Provider<List<FreelanceClassroom>>((ref) {
  return ref.watch(freelanceClassroomProvider).classrooms;
});

final upcomingClassroomsProvider = Provider<List<FreelanceClassroom>>((ref) {
  return ref.watch(freelanceClassroomProvider).classrooms
      .where((c) => c.isUpcoming)
      .toList();
});

final liveClassroomsProvider = Provider<List<FreelanceClassroom>>((ref) {
  return ref.watch(freelanceClassroomProvider).classrooms
      .where((c) => c.isLive)
      .toList();
});

final completedClassroomsProvider = Provider<List<FreelanceClassroom>>((ref) {
  return ref.watch(freelanceClassroomProvider).classrooms
      .where((c) => c.isCompleted)
      .toList();
});

final freelanceClassroomLoadingProvider = Provider<bool>((ref) {
  return ref.watch(freelanceClassroomProvider).isLoading;
});

final freelanceClassroomErrorProvider = Provider<String?>((ref) {
  return ref.watch(freelanceClassroomProvider).error;
});