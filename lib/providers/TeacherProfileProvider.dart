import 'package:equatable/equatable.dart';
import '../models/TeacherModel.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class TeacherProfileState extends Equatable {
  final bool isLoading;
  final TeacherProfile? teacher;
  final String? error;

  const TeacherProfileState({this.isLoading = false, this.teacher, this.error});

  TeacherProfileState copyWith({
    bool? isLoading,
    TeacherProfile? teacher,
    String? error,
  }) {
    return TeacherProfileState(
      isLoading: isLoading ?? this.isLoading,
      teacher: teacher ?? this.teacher,
      error: error,
    );
  }

  @override
  List<Object?> get props => [isLoading, teacher, error];
}

class TeacherProfileNotifier extends StateNotifier<TeacherProfileState> {
  TeacherProfileNotifier() : super(const TeacherProfileState());

  Future<void> fetchTeacherProfile(String token) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.get(
        Uri.parse("http://tourpicker.sohail.codes/api/teachers/profile"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final teacher = TeacherProfile.fromJson(data["teacher"]);
        state = state.copyWith(isLoading: false, teacher: teacher);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: "Failed: ${response.statusCode}",
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final teacherProvider =
    StateNotifierProvider<TeacherProfileNotifier, TeacherProfileState>(
      (ref) => TeacherProfileNotifier(),
    );
