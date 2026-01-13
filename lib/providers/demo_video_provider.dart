import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/demo_video_model.dart';
import '../services/demo_video_api_service.dart';

class DemoVideoState extends Equatable {
  final bool isLoading;
  final bool isUploading;
  final String? error;
  final String? uploadError;
  final List<DemoVideo> demoVideos;
  final DemoVideoResponse? uploadResponse;
  final String? successMessage;

  const DemoVideoState({
    this.isLoading = false,
    this.isUploading = false,
    this.error,
    this.uploadError,
    this.demoVideos = const [],
    this.uploadResponse,
    this.successMessage,
  });

  DemoVideoState copyWith({
    bool? isLoading,
    bool? isUploading,
    String? error,
    String? uploadError,
    List<DemoVideo>? demoVideos,
    DemoVideoResponse? uploadResponse,
    String? successMessage,
  }) {
    return DemoVideoState(
      isLoading: isLoading ?? this.isLoading,
      isUploading: isUploading ?? this.isUploading,
      error: error,
      uploadError: uploadError,
      demoVideos: demoVideos ?? this.demoVideos,
      uploadResponse: uploadResponse ?? this.uploadResponse,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isUploading,
    error,
    uploadError,
    demoVideos,
    uploadResponse,
    successMessage,
  ];
}

class DemoVideoNotifier extends StateNotifier<DemoVideoState> {
  DemoVideoNotifier() : super(const DemoVideoState());

  Future<bool> uploadDemoVideo({
    required DemoVideoRequest request,
    required String token,
    required File videoFile,
  }) async {
    state = state.copyWith(
      isUploading: true,
      uploadError: null,
      successMessage: null,
    );

    try {
      final response = await DemoVideoApiService.uploadDemoVideo(
        request: request,
        token: token,
        videoFile: videoFile,
      );

      state = state.copyWith(
        isUploading: false,
        uploadResponse: response,
        successMessage: response.message ?? 'Demo video uploaded successfully',
      );

      // Refresh demo videos list after successful upload
      await getDemoVideos(token);
      return true;
    } catch (e) {
      state = state.copyWith(isUploading: false, uploadError: e.toString());
      return false;
    }
  }

  Future<void> getDemoVideos(String token) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await DemoVideoApiService.getDemoVideos(token);
      state = state.copyWith(
        isLoading: false,
        demoVideos: response.demos ?? [],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void clearUploadError() {
    state = state.copyWith(uploadError: null);
  }

  void clearSuccessMessage() {
    state = state.copyWith(successMessage: null);
  }

  void clearUploadResponse() {
    state = state.copyWith(uploadResponse: null);
  }
}

final demoVideoProvider =
    StateNotifierProvider<DemoVideoNotifier, DemoVideoState>(
      (ref) => DemoVideoNotifier(),
    );
