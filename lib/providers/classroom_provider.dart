import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/classroom_api_service.dart';

class ClassroomScheduleState {
  final bool isLoading;
  final String? error;
  final bool success;
  ClassroomScheduleState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });
  ClassroomScheduleState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
  }) => ClassroomScheduleState(
    isLoading: isLoading ?? this.isLoading,
    error: error,
    success: success ?? this.success,
  );
}

class ClassroomScheduleNotifier extends StateNotifier<ClassroomScheduleState> {
  final ClassroomApiService api;
  ClassroomScheduleNotifier(this.api) : super(ClassroomScheduleState());

  Future<void> scheduleClass({
    required String title,
    required String description,
    required String subject,
    required List<String> students,
    required String liveLink,
    required DateTime startTime,
    required int duration,
    File? attachment,
  }) async {
    state = state.copyWith(isLoading: true, error: null, success: false);
    final result = await api.scheduleClass(
      title: title,
      description: description,
      subject: subject,
      students: students,
      liveLink: liveLink,
      startTime: startTime,
      duration: duration,
      attachment: attachment,
    );
    if (result) {
      state = state.copyWith(isLoading: false, error: null, success: true);
    } else {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to schedule class.',
        success: false,
      );
    }
  }

  void clear() {
    state = ClassroomScheduleState();
  }
}

final classroomScheduleProvider =
    StateNotifierProvider<ClassroomScheduleNotifier, ClassroomScheduleState>((
      ref,
    ) {
      return ClassroomScheduleNotifier(ClassroomApiService());
    });
