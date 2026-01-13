import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/livestream_model.dart';
import '../services/livestream_api_service.dart';

class LivestreamState {
  final bool isLoading;
  final String? error;
  final LivestreamResponse? livestreamResponse;

  LivestreamState({
    this.isLoading = false,
    this.error,
    this.livestreamResponse,
  });

  LivestreamState copyWith({
    bool? isLoading,
    String? error,
    LivestreamResponse? livestreamResponse,
  }) {
    return LivestreamState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      livestreamResponse: livestreamResponse ?? this.livestreamResponse,
    );
  }
}

class LivestreamNotifier extends StateNotifier<LivestreamState> {
  LivestreamNotifier() : super(LivestreamState());

  Future<void> fetchLivestreams() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await LivestreamApiService.fetchLivestreams();
      state = state.copyWith(isLoading: false, livestreamResponse: response);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void refreshLivestreams() {
    fetchLivestreams();
  }
}

final livestreamProvider =
    StateNotifierProvider<LivestreamNotifier, LivestreamState>(
      (ref) => LivestreamNotifier(),
    );
