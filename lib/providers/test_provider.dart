import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/test_model.dart';
import '../services/test_api_service.dart';

class TestUploadState {
  final bool isLoading;
  final String? error;
  final TestUploadResponse? response;

  TestUploadState({this.isLoading = false, this.error, this.response});

  TestUploadState copyWith({
    bool? isLoading,
    String? error,
    TestUploadResponse? response,
  }) {
    return TestUploadState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      response: response ?? this.response,
    );
  }
}

class TestUploadNotifier extends StateNotifier<TestUploadState> {
  TestUploadNotifier() : super(TestUploadState());

  Future<void> uploadTest(String token, TestUploadRequest request) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await TestApiService.uploadTest(
        token: token,
        request: request,
      );
      state = state.copyWith(isLoading: false, response: response);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void clearResponse() {
    state = state.copyWith(response: null);
  }
}

final testUploadProvider =
    StateNotifierProvider<TestUploadNotifier, TestUploadState>((ref) {
      return TestUploadNotifier();
    });
