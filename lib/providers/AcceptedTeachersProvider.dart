import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/AcceptedTeacherModel.dart';
import '../services/accepted_teachers_api_service.dart';

class AcceptedTeachersState extends Equatable {
  final bool isLoading;
  final List<AcceptedTeacher>? teachers;
  final String? error;
  final String? message;
  final int? count;

  const AcceptedTeachersState({
    this.isLoading = false,
    this.teachers,
    this.error,
    this.message,
    this.count,
  });

  AcceptedTeachersState copyWith({
    bool? isLoading,
    List<AcceptedTeacher>? teachers,
    String? error,
    String? message,
    int? count,
  }) {
    return AcceptedTeachersState(
      isLoading: isLoading ?? this.isLoading,
      teachers: teachers ?? this.teachers,
      error: error,
      message: message ?? this.message,
      count: count ?? this.count,
    );
  }

  @override
  List<Object?> get props => [isLoading, teachers, error, message, count];
}

class AcceptedTeachersNotifier extends StateNotifier<AcceptedTeachersState> {
  AcceptedTeachersNotifier() : super(const AcceptedTeachersState());

  Future<void> fetchAcceptedTeachers(String token) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await AcceptedTeachersApiService.fetchAcceptedTeachers(
        token,
      );
      state = state.copyWith(
        isLoading: false,
        teachers: response.teachers,
        message: response.message,
        count: response.count,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final acceptedTeachersProvider =
    StateNotifierProvider<AcceptedTeachersNotifier, AcceptedTeachersState>(
      (ref) => AcceptedTeachersNotifier(),
    );
