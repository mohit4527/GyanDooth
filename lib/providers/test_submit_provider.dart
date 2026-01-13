import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/test_submit_api_service.dart';

class TestSubmitState {
  final bool isLoading;
  final String? error;
  final bool success;
  final String? message;

  TestSubmitState({
    this.isLoading = false,
    this.error,
    this.success = false,
    this.message,
  });

  TestSubmitState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
    String? message,
  }) {
    return TestSubmitState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      success: success ?? this.success,
      message: message ?? this.message,
    );
  }
}

class TestSubmitNotifier extends StateNotifier<TestSubmitState> {
  TestSubmitNotifier() : super(TestSubmitState());

  Future<void> submitTest({
    required String testId,
    required String studentId,
    required String answerFilePath,
  }) async {
    state = state.copyWith(isLoading: true, error: null, success: false);
    try {
      final response = await TestSubmitApiService.submitTestAnswer(
        testId: testId,
        studentId: studentId,
        answerFilePath: answerFilePath,
      );
      state = state.copyWith(
        isLoading: false,
        success: response.success,
        message: response.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        success: false,
      );
    }
  }

  void clear() {
    state = TestSubmitState();
  }
}

final testSubmitProvider =
    StateNotifierProvider<TestSubmitNotifier, TestSubmitState>(
      (ref) => TestSubmitNotifier(),
    );
