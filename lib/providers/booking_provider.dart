import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/booking_model.dart';
import '../services/booking_api_service.dart';

// Booking state class
class BookingState {
  final bool isLoading;
  final String? error;
  final BookingResponse? response;

  BookingState({this.isLoading = false, this.error, this.response});

  BookingState copyWith({
    bool? isLoading,
    String? error,
    BookingResponse? response,
  }) {
    return BookingState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      response: response ?? this.response,
    );
  }
}

// Booking notifier
class BookingNotifier extends StateNotifier<BookingState> {
  BookingNotifier() : super(BookingState());

  Future<bool> createBooking(BookingRequest request) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await BookingApiService.createBooking(request);
      state = state.copyWith(isLoading: false, response: response);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  void clearState() {
    state = BookingState();
  }
}

// Provider
final bookingProvider = StateNotifierProvider<BookingNotifier, BookingState>(
  (ref) => BookingNotifier(),
);

// Teacher Requests state class
class TeacherRequestsState {
  final bool isLoading;
  final String? error;
  final TeacherBookingsResponse? response;
  final bool isUpdating;

  TeacherRequestsState({
    this.isLoading = false,
    this.error,
    this.response,
    this.isUpdating = false,
  });

  TeacherRequestsState copyWith({
    bool? isLoading,
    String? error,
    TeacherBookingsResponse? response,
    bool? isUpdating,
  }) {
    return TeacherRequestsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      response: response ?? this.response,
      isUpdating: isUpdating ?? this.isUpdating,
    );
  }
}

// Teacher Requests notifier
class TeacherRequestsNotifier extends StateNotifier<TeacherRequestsState> {
  TeacherRequestsNotifier() : super(TeacherRequestsState());

  Future<void> fetchTeacherRequests() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await BookingApiService.getTeacherBookings();
      state = state.copyWith(isLoading: false, response: response);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> updateBookingStatus(String bookingId, String status) async {
    state = state.copyWith(isUpdating: true, error: null);

    try {
      final success = await BookingApiService.updateBookingStatus(
        bookingId,
        status,
      );
      if (success) {
        // Refresh the list after successful update
        await fetchTeacherRequests();
      }
      state = state.copyWith(isUpdating: false);
      return success;
    } catch (e) {
      state = state.copyWith(isUpdating: false, error: e.toString());
      return false;
    }
  }

  void clearState() {
    state = TeacherRequestsState();
  }
}

// Teacher Requests Provider
final teacherRequestsProvider =
    StateNotifierProvider<TeacherRequestsNotifier, TeacherRequestsState>(
      (ref) => TeacherRequestsNotifier(),
    );

// Student Bookings state class
class StudentBookingsState {
  final bool isLoading;
  final String? error;
  final StudentBookingsResponse? response;

  StudentBookingsState({this.isLoading = false, this.error, this.response});

  StudentBookingsState copyWith({
    bool? isLoading,
    String? error,
    StudentBookingsResponse? response,
  }) {
    return StudentBookingsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      response: response ?? this.response,
    );
  }
}

// Student Bookings notifier
class StudentBookingsNotifier extends StateNotifier<StudentBookingsState> {
  StudentBookingsNotifier() : super(StudentBookingsState());

  Future<void> fetchStudentBookings() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await BookingApiService.getStudentBookings();
      state = state.copyWith(isLoading: false, response: response);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearState() {
    state = StudentBookingsState();
  }
}

// Student Bookings Provider
final studentBookingsProvider =
    StateNotifierProvider<StudentBookingsNotifier, StudentBookingsState>(
      (ref) => StudentBookingsNotifier(),
    );
