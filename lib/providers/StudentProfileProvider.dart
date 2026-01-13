import 'package:equatable/equatable.dart';
import '../models/StudentProfileModel.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// ✅ Riverpod ke liye immutable state
class StudentState extends Equatable {
  final bool isLoading;
  final Student? student;
  final String? error;

  const StudentState({this.isLoading = false, this.student, this.error});

  StudentState copyWith({bool? isLoading, Student? student, String? error}) {
    return StudentState(
      isLoading: isLoading ?? this.isLoading,
      student: student ?? this.student,
      error: error,
    );
  }

  @override
  List<Object?> get props => [isLoading, student, error];
}

class StudentNotifier extends StateNotifier<StudentState> {
  StudentNotifier() : super(const StudentState());

  /// ✅ Fetch student profile
  Future<void> fetchStudentProfile(String token) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await http.get(
        Uri.parse('http://tourpicker.sohail.codes/api/students/profile'),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final studentJson = data["student"];
        final student = Student.fromJson(studentJson);
        state = state.copyWith(isLoading: false, student: student);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: "Failed to load profile: ${response.statusCode}",
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// ✅ Update student profile - FIXED
  Future<bool> updateStudentProfile(
    String token,
    Map<String, dynamic> body,
  ) async {
    print("========================================");
    print("🔵 UPDATE PROFILE STARTED");
    print("Token: ${token.substring(0, 20)}...");
    print("Body: $body");
    print("========================================");
    
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      final uri = Uri.parse("http://tourpicker.sohail.codes/api/students/profile");
      print("🌐 Sending PUT request to: $uri");
      
      final response = await http.put(
        uri,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: json.encode(body),
      );

      print("📥 Response Status: ${response.statusCode}");
      print("📥 Response Body: ${response.body}");
      print("========================================");

      if (response.statusCode == 200) {
        print("✅ Update successful!");
        final data = json.decode(response.body);
        state = state.copyWith(
          isLoading: false,
          student: Student.fromJson(data["student"]),
        );
        return true;
      } else {
        print("❌ Update failed with status: ${response.statusCode}");
        
        // ✅ FIXED: Provide proper error message
        String errorMessage = "Update failed with status ${response.statusCode}";
        
        try {
          final errorData = json.decode(response.body);
          print("Error data from server: $errorData");
          
          if (errorData["message"] != null) {
            errorMessage = errorData["message"];
          } else if (errorData["error"] != null) {
            errorMessage = errorData["error"];
          } else if (errorData["msg"] != null) {
            errorMessage = errorData["msg"];
          }
        } catch (e) {
          print("Could not parse error response: $e");
          errorMessage = "Server error: ${response.statusCode}";
        }
        
        print("Final error message: $errorMessage");
        state = state.copyWith(isLoading: false, error: errorMessage);
        return false;
      }
    } catch (e, stackTrace) {
      print("❌ EXCEPTION in updateStudentProfile");
      print("Exception: $e");
      print("StackTrace: $stackTrace");
      
      state = state.copyWith(
        isLoading: false, 
        error: "Network error: ${e.toString()}",
      );
      return false;
    }
  }
}

final studentProvider = StateNotifierProvider<StudentNotifier, StudentState>((
  ref,
) {
  return StudentNotifier();
});