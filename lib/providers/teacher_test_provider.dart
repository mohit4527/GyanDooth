import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/teacher_test_model.dart';
import '../services/teacher_test_api_service.dart';

class TeacherTestState {
  final bool isLoading;
  final String? error;
  final List<TeacherTest> tests;

  TeacherTestState({this.isLoading = false, this.error, this.tests = const []});

  TeacherTestState copyWith({
    bool? isLoading,
    String? error,
    List<TeacherTest>? tests,
  }) {
    return TeacherTestState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      tests: tests ?? this.tests,
    );
  }
}

class TeacherTestNotifier extends StateNotifier<TeacherTestState> {
  TeacherTestNotifier() : super(TeacherTestState());

  Future<void> fetchTests(String token) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await TeacherTestApiService.fetchTeacherTests(token);
      state = state.copyWith(isLoading: false, tests: response.tests);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final teacherTestProvider =
    StateNotifierProvider<TeacherTestNotifier, TeacherTestState>(
      (ref) => TeacherTestNotifier(),
    );
