import 'package:equatable/equatable.dart';
import '../models/TeacherDemoModel.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class TeacherDemoState extends Equatable {
  final bool isLoading;
  final List<TeacherDemo> demos;
  final String? error;

  const TeacherDemoState({
    this.isLoading = false,
    this.demos = const [],
    this.error,
  });

  TeacherDemoState copyWith({
    bool? isLoading,
    List<TeacherDemo>? demos,
    String? error,
  }) {
    return TeacherDemoState(
      isLoading: isLoading ?? this.isLoading,
      demos: demos ?? this.demos,
      error: error,
    );
  }

  @override
  List<Object?> get props => [isLoading, demos, error];
}

class TeacherDemoNotifier extends StateNotifier<TeacherDemoState> {
  TeacherDemoNotifier() : super(const TeacherDemoState());

  Future<void> fetchTeacherDemos(String teacherId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await http.get(
        Uri.parse(
          "http://tourpicker.sohail.codes/api/teachers/$teacherId/demos",
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final demosJson = data["demos"] as List;
        final demos = demosJson.map((e) => TeacherDemo.fromJson(e)).toList();
        state = state.copyWith(isLoading: false, demos: demos);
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

final teacherDemoProvider =
    StateNotifierProvider<TeacherDemoNotifier, TeacherDemoState>(
      (ref) => TeacherDemoNotifier(),
    );
