import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/my_student_model.dart';
import '../services/my_students_api_service.dart';

class MyStudentsState {
  final bool isLoading;
  final String? error;
  final List<MyStudent> students;

  MyStudentsState({
    this.isLoading = false,
    this.error,
    this.students = const [],
  });

  MyStudentsState copyWith({
    bool? isLoading,
    String? error,
    List<MyStudent>? students,
  }) {
    return MyStudentsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      students: students ?? this.students,
    );
  }
}

class MyStudentsNotifier extends StateNotifier<MyStudentsState> {
  MyStudentsNotifier() : super(MyStudentsState());

  Future<void> fetchMyStudents(String token) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final students = await MyStudentsApiService.fetchMyStudents(token);
      state = state.copyWith(isLoading: false, students: students);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final myStudentsProvider =
    StateNotifierProvider<MyStudentsNotifier, MyStudentsState>(
      (ref) => MyStudentsNotifier(),
    );
