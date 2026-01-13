import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/material_model.dart';
import '../services/material_api_service.dart';

class MaterialState extends Equatable {
  final bool isLoading;
  final bool isUploading;
  final String? error;
  final String? uploadError;
  final List<MaterialModel> materials;
  final MaterialResponse? uploadResponse;
  final String? successMessage;
  final String subscriptionStatus;

  const MaterialState({
    this.isLoading = false,
    this.isUploading = false,
    this.error,
    this.uploadError,
    this.materials = const [],
    this.uploadResponse,
    this.successMessage,
    this.subscriptionStatus = 'inactive',
  });

  MaterialState copyWith({
    bool? isLoading,
    bool? isUploading,
    String? error,
    String? uploadError,
    List<MaterialModel>? materials,
    MaterialResponse? uploadResponse,
    String? successMessage,
    String? subscriptionStatus,
  }) {
    return MaterialState(
      isLoading: isLoading ?? this.isLoading,
      isUploading: isUploading ?? this.isUploading,
      error: error,
      uploadError: uploadError,
      materials: materials ?? this.materials,
      uploadResponse: uploadResponse ?? this.uploadResponse,
      successMessage: successMessage,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isUploading,
    error,
    uploadError,
    materials,
    uploadResponse,
    successMessage,
    subscriptionStatus,
  ];
}

class MaterialNotifier extends StateNotifier<MaterialState> {
  MaterialNotifier() : super(const MaterialState());

  Future<bool> uploadMaterial(MaterialRequest request, String token) async {
    state = state.copyWith(
      isUploading: true,
      uploadError: null,
      successMessage: null,
    );

    try {
      final response = await MaterialApiService.uploadMaterial(request, token);
      state = state.copyWith(
        isUploading: false,
        uploadResponse: response,
        successMessage: response.message,
      );

      // Refresh materials list after successful upload
      await getMaterials(token);
      return true;
    } catch (e) {
      state = state.copyWith(isUploading: false, uploadError: e.toString());
      return false;
    }
  }

  Future<bool> uploadMaterialWithFiles({
    required MaterialRequest request,
    required String token,
    File? videoFile,
    File? pdfFile,
  }) async {
    state = state.copyWith(
      isUploading: true,
      uploadError: null,
      successMessage: null,
    );

    try {
      final response = await MaterialApiService.uploadMaterialWithFiles(
        request: request,
        token: token,
        videoFile: videoFile,
        pdfFile: pdfFile,
      );
      state = state.copyWith(
        isUploading: false,
        uploadResponse: response,
        successMessage: response.message,
      );

      // Refresh materials list after successful upload
      await getMaterials(token);
      return true;
    } catch (e) {
      state = state.copyWith(isUploading: false, uploadError: e.toString());
      return false;
    }
  }

  Future<void> getMaterials(String token) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await MaterialApiService.getMaterials(token);
      // Extract subscription status from response
      // Note: We need to update MaterialApiService to return full response
      state = state.copyWith(
        isLoading: false,
        materials: response.materials,
        subscriptionStatus: response.subscription ?? 'inactive',
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> getMaterialsBySubject(
    String subject,
    String topics,
    String token,
  ) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await MaterialApiService.getMaterialsBySubject(
        subject,
        topics,
        token,
      );
      state = state.copyWith(isLoading: false, materials: response.materials);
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

  void resetState() {
    state = const MaterialState();
  }

  // Get teacher's materials
  Future<void> getTeacherMaterials(String token) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await MaterialApiService.getTeacherMaterials(token);
      state = state.copyWith(isLoading: false, materials: response.materials);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Update material
  Future<bool> updateMaterial({
    required String materialId,
    required String token,
    String? className,
    String? subject,
    String? topic,
    String? title,
    String? description,
    String? youtubeLink,
    String? contentType,
    File? videoFile,
    File? pdfFile,
  }) async {
    state = state.copyWith(
      isUploading: true,
      uploadError: null,
      successMessage: null,
    );

    try {
      final response = await MaterialApiService.updateMaterial(
        materialId: materialId,
        token: token,
        className: className,
        subject: subject,
        topic: topic,
        title: title,
        description: description,
        youtubeLink: youtubeLink,
        contentType: contentType,
        videoFile: videoFile,
        pdfFile: pdfFile,
      );
      state = state.copyWith(
        isUploading: false,
        uploadResponse: response,
        successMessage: response.message,
      );

      // Refresh materials list after successful update
      await getTeacherMaterials(token);
      return true;
    } catch (e) {
      state = state.copyWith(isUploading: false, uploadError: e.toString());
      return false;
    }
  }

  // Delete material
  Future<bool> deleteMaterial({
    required String materialId,
    required String token,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final success = await MaterialApiService.deleteMaterial(
        materialId: materialId,
        token: token,
      );

      if (success) {
        // Refresh materials list after successful deletion
        await getTeacherMaterials(token);
      }

      state = state.copyWith(isLoading: false);
      return success;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final materialProvider = StateNotifierProvider<MaterialNotifier, MaterialState>(
  (ref) => MaterialNotifier(),
);
