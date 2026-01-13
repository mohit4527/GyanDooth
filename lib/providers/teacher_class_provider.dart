import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/student_class_model.dart';
import '../services/teacher_class_api_service.dart';

class TeacherClassState {
  final bool isLoading;
  final String? error;
  final List<StudentClassModel> classes;
  TeacherClassState({
    this.isLoading = false,
    this.error,
    this.classes = const [],
  });
  TeacherClassState copyWith({
    bool? isLoading,
    String? error,
    List<StudentClassModel>? classes,
  }) => TeacherClassState(
    isLoading: isLoading ?? this.isLoading,
    error: error,
    classes: classes ?? this.classes,
  );
}

class TeacherClassNotifier extends StateNotifier<TeacherClassState> {
  TeacherClassNotifier() : super(TeacherClassState());

  Future<void> fetchClasses() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await TeacherClassApiService.fetchTeacherClasses();
      state = state.copyWith(isLoading: false, classes: result, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final teacherClassProvider =
    StateNotifierProvider<TeacherClassNotifier, TeacherClassState>((ref) {
      return TeacherClassNotifier();
    });
