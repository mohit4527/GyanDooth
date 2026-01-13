import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/material_model.dart';
import '../services/stream_material_api_service.dart';

class StreamMaterialState {
  final bool isLoading;
  final StreamMaterialResponse? materialResponse;
  final String? error;

  StreamMaterialState({
    this.isLoading = false,
    this.materialResponse,
    this.error,
  });

  StreamMaterialState copyWith({
    bool? isLoading,
    StreamMaterialResponse? materialResponse,
    String? error,
  }) {
    return StreamMaterialState(
      isLoading: isLoading ?? this.isLoading,
      materialResponse: materialResponse ?? this.materialResponse,
      error: error,
    );
  }
}

class StreamMaterialNotifier extends StateNotifier<StreamMaterialState> {
  StreamMaterialNotifier() : super(StreamMaterialState());

  Future<void> fetchStreamMaterials(String streamId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final materialResponse =
          await StreamMaterialApiService.fetchStreamMaterials(streamId);
      state = state.copyWith(
        isLoading: false,
        materialResponse: materialResponse,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void clearMaterials() {
    state = StreamMaterialState();
  }
}

final streamMaterialProvider =
    StateNotifierProvider<StreamMaterialNotifier, StreamMaterialState>(
      (ref) => StreamMaterialNotifier(),
    );
