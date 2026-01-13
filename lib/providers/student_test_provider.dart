import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/student_test_model.dart';
import '../services/student_test_api_service.dart';

class StudentTestState {
  final bool isLoading;
  final String? error;
  final List<StudentTest> tests;

  StudentTestState({this.isLoading = false, this.error, this.tests = const []});

  StudentTestState copyWith({
    bool? isLoading,
    String? error,
    List<StudentTest>? tests,
  }) {
    return StudentTestState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      tests: tests ?? this.tests,
    );
  }
}

class StudentTestNotifier extends StateNotifier<StudentTestState> {
  StudentTestNotifier() : super(StudentTestState());

  Future<void> fetchTests(String studentId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await StudentTestApiService.fetchStudentTests(studentId);
      state = state.copyWith(isLoading: false, tests: response.tests);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final studentTestProvider =
    StateNotifierProvider<StudentTestNotifier, StudentTestState>(
      (ref) => StudentTestNotifier(),
    );
