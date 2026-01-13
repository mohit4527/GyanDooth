import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/test_result_model.dart';
import '../services/test_result_api_service.dart';

class TestResultState {
  final bool isLoading;
  final String? error;
  final List<TestResult> results;

  TestResultState({
    this.isLoading = false,
    this.error,
    this.results = const [],
  });

  TestResultState copyWith({
    bool? isLoading,
    String? error,
    List<TestResult>? results,
  }) {
    return TestResultState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      results: results ?? this.results,
    );
  }
}

class TestResultNotifier extends StateNotifier<TestResultState> {
  TestResultNotifier() : super(TestResultState());

  Future<void> fetchResults(String studentId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await TestResultApiService.fetchTestResults(studentId);
      state = state.copyWith(isLoading: false, results: response.results);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final testResultProvider =
    StateNotifierProvider<TestResultNotifier, TestResultState>(
      (ref) => TestResultNotifier(),
    );
