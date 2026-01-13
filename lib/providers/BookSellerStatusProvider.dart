import 'package:equatable/equatable.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:http/http.dart' as http;
import '../models/BookSellStatusModel.dart';

abstract class BookingState extends Equatable {
  const BookingState();

  @override
  List<Object?> get props => [];
}

class BookingLoading extends BookingState {}

class BookingData extends BookingState {
  final List<BookingRequest> bookings;

  const BookingData(this.bookings);

  @override
  List<Object?> get props => [bookings];
}

class BookingError extends BookingState {
  final String message;

  const BookingError(this.message);

  @override
  List<Object?> get props => [message];
}

class BookingNotifier extends StateNotifier<BookingState> {
  BookingNotifier() : super(BookingLoading());

  Future<void> fetchBookings() async {
    final userId = await SessionManager.getUserId();
    print("userId in booking notifier: $userId");
    state = BookingLoading();
    try {
      final response = await http.get(
        Uri.parse(
          "http://tourpicker.sohail.codes/api/books/bookings/seller/$userId",
        ),
      );

      print("Response Status: ${response.statusCode}");
      print("Response Body of seller status----------- : ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // API response directly contains 'requests' array
        final bookingResponse = BookingResponse.fromJson(data);
        final bookings = bookingResponse.requests ?? [];

        state = BookingData(bookings);
      } else {
        state = BookingError("Failed: ${response.statusCode}");
      }
    } catch (e) {
      state = BookingError("Error: $e");
    }
  }
}

final bookingProvider = StateNotifierProvider<BookingNotifier, BookingState>((
  ref,
) {
  return BookingNotifier();
});
