import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/booking_api_service.dart';
import '../services/public_teachers_api_service.dart';

class BookedTeacher {
  final String bookingId;
  final String? teacherId;
  final String? teacherName;
  final String? bookingType;
  final String? paymentStatus;
  final String? status;
  final int? fee;
  final DateTime? bookedAt;

  BookedTeacher({
    required this.bookingId,
    this.teacherId,
    this.teacherName,
    this.bookingType,
    this.paymentStatus,
    this.status,
    this.fee,
    this.bookedAt,
  });

  factory BookedTeacher.fromJson(Map<String, dynamic> json) {
    return BookedTeacher(
      bookingId: json['_id']?.toString() ?? '',
      teacherId:
          json['teacherId']?.toString() ?? json['teacher']?['_id']?.toString(),
      teacherName: json['teacher']?['name']?.toString(),
      bookingType: json['type']?.toString(),
      paymentStatus: json['paymentStatus']?.toString(),
      status: json['status']?.toString(),
      fee: _parseInt(json['fee']),
      bookedAt: _parseDateTime(json['createdAt']),
    );
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  BookedTeacher copyWith({String? teacherId, String? teacherName}) {
    return BookedTeacher(
      bookingId: bookingId,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      bookingType: bookingType,
      paymentStatus: paymentStatus,
      status: status,
      fee: fee,
      bookedAt: bookedAt,
    );
  }
}

class BookedTeachersState extends Equatable {
  final bool isLoading;
  final List<BookedTeacher>? teachers;
  final String? error;
  final int count;

  const BookedTeachersState({
    this.isLoading = false,
    this.teachers,
    this.error,
    this.count = 0,
  });

  BookedTeachersState copyWith({
    bool? isLoading,
    List<BookedTeacher>? teachers,
    String? error,
    int? count,
  }) {
    return BookedTeachersState(
      isLoading: isLoading ?? this.isLoading,
      teachers: teachers ?? this.teachers,
      error: error,
      count: count ?? this.count,
    );
  }

  @override
  List<Object?> get props => [isLoading, teachers, error, count];
}

class BookedTeachersNotifier extends StateNotifier<BookedTeachersState> {
  BookedTeachersNotifier() : super(const BookedTeachersState());

  // Track booked teacher IDs for quick lookup
  final Map<String, BookedTeacher> _bookedTeachersMap = {};

  Map<String, BookedTeacher> get bookedTeachersMap => _bookedTeachersMap;

  Future<void> fetchBookedTeachers() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('📚 Fetching booked teachers by checking all public teachers...');
      
      // Since /booking/my and /booking/student/my don't work (404/500),
      // we'll fetch all public teachers and check each one individually
      final publicTeachersResponse = await PublicTeachersApiService.fetchPublicTeachers();
      final publicTeachers = publicTeachersResponse.teachers;
      
      print('📊 Found ${publicTeachers.length} public teachers, checking each for bookings...');

      // Clear and rebuild the map
      _bookedTeachersMap.clear();
      final bookedTeachers = <BookedTeacher>[];

      // Check each teacher individually
      for (var teacher in publicTeachers) {
        final teacherId = teacher.id;
        final teacherName = teacher.name;
        
        try {
          final result = await BookingApiService.checkTeacherBooking(teacherId);
          if (result != null && result['booked'] == true) {
            final booking = result['booking'] as Map<String, dynamic>;
            final bookedTeacher = BookedTeacher(
              bookingId: booking['_id']?.toString() ?? '',
              teacherId: teacherId,
              teacherName: teacherName,
              bookingType: booking['type']?.toString(),
              paymentStatus: booking['paymentStatus']?.toString(),
              status: booking['status']?.toString(),
              fee: booking['fee'] is int ? booking['fee'] : null,
              bookedAt: booking['createdAt'] != null
                  ? DateTime.tryParse(booking['createdAt'].toString())
                  : null,
            );

            _bookedTeachersMap[teacherId] = bookedTeacher;
            bookedTeachers.add(bookedTeacher);
            print('✅ Found booking for teacher: $teacherName ($teacherId)');
          }
        } catch (e) {
          print('⚠️ Error checking teacher $teacherId: $e');
          // Continue checking other teachers
        }
      }

      print('✅ Total booked teachers: ${bookedTeachers.length}');
      print('📋 Booked teacher IDs: ${_bookedTeachersMap.keys.toList()}');

      state = state.copyWith(
        isLoading: false,
        teachers: bookedTeachers,
        count: bookedTeachers.length,
      );
    } catch (e) {
      print('❌ Error fetching booked teachers: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Check if a teacher is booked using the check-booking API
  Future<bool> checkAndCacheTeacherBooking(String teacherId) async {
    // First check cache
    if (_bookedTeachersMap.containsKey(teacherId)) {
      return true;
    }

    try {
      final result = await BookingApiService.checkTeacherBooking(teacherId);
      if (result != null && result['booked'] == true) {
        final booking = result['booking'] as Map<String, dynamic>;
        final bookedTeacher = BookedTeacher(
          bookingId: booking['_id']?.toString() ?? '',
          teacherId: teacherId,
          bookingType: booking['type']?.toString(),
          paymentStatus: booking['paymentStatus']?.toString(),
          status: booking['status']?.toString(),
          fee: booking['fee'] is int ? booking['fee'] : null,
          bookedAt: booking['createdAt'] != null
              ? DateTime.tryParse(booking['createdAt'].toString())
              : null,
        );

        _bookedTeachersMap[teacherId] = bookedTeacher;

        // Update state
        final currentTeachers = state.teachers ?? [];
        final updatedTeachers = [...currentTeachers];

        final existingIndex = updatedTeachers.indexWhere(
          (t) => t.teacherId == teacherId,
        );
        if (existingIndex >= 0) {
          updatedTeachers[existingIndex] = bookedTeacher;
        } else {
          updatedTeachers.add(bookedTeacher);
        }

        state = state.copyWith(
          teachers: updatedTeachers,
          count: updatedTeachers.length,
        );

        return true;
      }
      return false;
    } catch (e) {
      print('❌ Error checking teacher booking: $e');
      return false;
    }
  }

  bool isTeacherBooked(String teacherId) {
    return _bookedTeachersMap.containsKey(teacherId);
  }

  BookedTeacher? getBookedTeacher(String teacherId) {
    return _bookedTeachersMap[teacherId];
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final bookedTeachersProvider =
    StateNotifierProvider<BookedTeachersNotifier, BookedTeachersState>(
      (ref) => BookedTeachersNotifier(),
    );
