import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/live_classes_list_model.dart';
import '../services/live_classes_list_api_service.dart';
import '../services/live_class_api_service.dart';

class LiveClassesListState {
  final bool isLoading;
  final String? error;
  final LiveClassesResponse? liveClassesResponse;

  LiveClassesListState({
    this.isLoading = false,
    this.error,
    this.liveClassesResponse,
  });

  LiveClassesListState copyWith({
    bool? isLoading,
    String? error,
    LiveClassesResponse? liveClassesResponse,
  }) {
    return LiveClassesListState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      liveClassesResponse: liveClassesResponse ?? this.liveClassesResponse,
    );
  }
}

class LiveClassesListNotifier extends StateNotifier<LiveClassesListState> {
  LiveClassesListNotifier() : super(LiveClassesListState());

  Future<void> fetchLiveClasses() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await LiveClassesListApiService.fetchLiveClasses();
      state = state.copyWith(isLoading: false, liveClassesResponse: response);
    } catch (e) {
      print('Provider error: $e'); // Debug
      String errorMessage = 'Failed to load live classes';

      if (e.toString().contains('Teacher ID not found')) {
        errorMessage = 'Please login again as teacher';
      } else if (e.toString().contains('No route to host') ||
          e.toString().contains('Connection failed')) {
        errorMessage = 'No internet connection';
      } else if (e.toString().contains('timeout')) {
        errorMessage = 'Connection timeout. Please try again';
      }

      state = state.copyWith(isLoading: false, error: errorMessage);
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void refreshLiveClasses() {
    fetchLiveClasses();
  }

  Future<void> createLiveClass(dynamic request) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // Import the service at the top of the file and use it here
      await LiveClassApiService.createLiveClass(request);
      // After successful creation, refresh the list
      await fetchLiveClasses();
    } catch (e) {
      print('Create class error: $e'); // Debug
      String errorMessage = 'Failed to create live class';

      if (e.toString().contains('Teacher ID not found')) {
        errorMessage = 'Please login again as teacher';
      } else if (e.toString().contains('No route to host') ||
          e.toString().contains('Connection failed')) {
        errorMessage = 'No internet connection';
      } else if (e.toString().contains('timeout')) {
        errorMessage = 'Connection timeout. Please try again';
      }

      state = state.copyWith(isLoading: false, error: errorMessage);
      throw Exception(errorMessage);
    }
  }
}

final liveClassesListProvider =
    StateNotifierProvider<LiveClassesListNotifier, LiveClassesListState>(
      (ref) => LiveClassesListNotifier(),
    );
