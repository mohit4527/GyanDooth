import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/youtube_livestream_model.dart';
import '../services/youtube_livestream_service.dart';

class YouTubeLivestreamState {
  final bool isLoading;
  final String? error;
  final YouTubeLivestreamResponse? response;

  YouTubeLivestreamState({this.isLoading = false, this.error, this.response});

  YouTubeLivestreamState copyWith({
    bool? isLoading,
    String? error,
    YouTubeLivestreamResponse? response,
  }) {
    return YouTubeLivestreamState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      response: response ?? this.response,
    );
  }
}

class YouTubeLivestreamNotifier extends StateNotifier<YouTubeLivestreamState> {
  YouTubeLivestreamNotifier() : super(YouTubeLivestreamState());

  Future<void> fetchLivestreams() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await YouTubeLivestreamService.fetchStudentLivestreams();
      print('📺 Provider: Loaded ${response.streams.length} livestreams');

      state = state.copyWith(isLoading: false, response: response);
    } catch (e) {
      print('❌ Provider error: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  Future<void> refreshLivestreams() async {
    await fetchLivestreams();
  }
}

// Provider instance
final youtubeLivestreamProvider =
    StateNotifierProvider<YouTubeLivestreamNotifier, YouTubeLivestreamState>(
      (ref) => YouTubeLivestreamNotifier(),
    );
