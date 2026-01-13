import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/student_class_model.dart';
import '../services/student_class_api_service.dart';

class StudentClassState {
  final bool isLoading;
  final String? error;
  final List<StudentClassModel> classes;
  StudentClassState({
    this.isLoading = false,
    this.error,
    this.classes = const [],
  });
  StudentClassState copyWith({
    bool? isLoading,
    String? error,
    List<StudentClassModel>? classes,
  }) => StudentClassState(
    isLoading: isLoading ?? this.isLoading,
    error: error,
    classes: classes ?? this.classes,
  );
}

class StudentClassNotifier extends StateNotifier<StudentClassState> {
  StudentClassNotifier() : super(StudentClassState());

  Future<void> fetchClasses() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await StudentClassApiService.fetchStudentClasses();
      state = state.copyWith(isLoading: false, classes: result, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final studentClassProvider =
    StateNotifierProvider<StudentClassNotifier, StudentClassState>((ref) {
      return StudentClassNotifier();
    });
