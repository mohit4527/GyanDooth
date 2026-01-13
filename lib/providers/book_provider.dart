import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/book_model.dart';
import '../models/booking_model.dart';
import '../services/book_api_service.dart';

// Book state class
class BookState {
  final bool isLoading;
  final bool isBookingLoading;
  final bool isBuyerBookingsLoading;
  final String? error;
  final String? bookingError;
  final String? buyerBookingsError;
  final BookResponse? response;
  final BookBookingResponse? bookingResponse;
  final List<Book> books;
  final List<BookBuyerBooking> buyerBookings;
  final Map<String, bool> bookingLoadingStates; // Per-book loading states
  final Map<String, String> bookingErrors; // Per-book errors
  final Map<String, BookBookingResponse> bookingResponses; // Per-book responses

  BookState({
    this.isLoading = false,
    this.isBookingLoading = false,
    this.isBuyerBookingsLoading = false,
    this.error,
    this.bookingError,
    this.buyerBookingsError,
    this.response,
    this.bookingResponse,
    this.books = const [],
    this.buyerBookings = const [],
    this.bookingLoadingStates = const {},
    this.bookingErrors = const {},
    this.bookingResponses = const {},
  });

  BookState copyWith({
    bool? isLoading,
    bool? isBookingLoading,
    bool? isBuyerBookingsLoading,
    String? error,
    String? bookingError,
    String? buyerBookingsError,
    BookResponse? response,
    BookBookingResponse? bookingResponse,
    List<Book>? books,
    List<BookBuyerBooking>? buyerBookings,
    Map<String, bool>? bookingLoadingStates,
    Map<String, String>? bookingErrors,
    Map<String, BookBookingResponse>? bookingResponses,
  }) {
    return BookState(
      isLoading: isLoading ?? this.isLoading,
      isBookingLoading: isBookingLoading ?? this.isBookingLoading,
      isBuyerBookingsLoading:
          isBuyerBookingsLoading ?? this.isBuyerBookingsLoading,
      error: error,
      bookingError: bookingError,
      buyerBookingsError: buyerBookingsError,
      response: response ?? this.response,
      bookingResponse: bookingResponse ?? this.bookingResponse,
      books: books ?? this.books,
      buyerBookings: buyerBookings ?? this.buyerBookings,
      bookingLoadingStates: bookingLoadingStates ?? this.bookingLoadingStates,
      bookingErrors: bookingErrors ?? this.bookingErrors,
      bookingResponses: bookingResponses ?? this.bookingResponses,
    );
  }

  // Helper methods for per-book booking state
  bool isBookingLoadingForBook(String bookId) {
    return bookingLoadingStates[bookId] ?? false;
  }

  String? getBookingErrorForBook(String bookId) {
    return bookingErrors[bookId];
  }

  BookBookingResponse? getBookingResponseForBook(String bookId) {
    return bookingResponses[bookId];
  }
}

// Book notifier
class BookNotifier extends StateNotifier<BookState> {
  BookNotifier() : super(BookState());

  Future<bool> postBook(BookRequest request) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await BookApiService.postBook(request);
      state = state.copyWith(isLoading: false, response: response);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> getAllBooks() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final books = await BookApiService.getAllBooks();
      state = state.copyWith(isLoading: false, books: books);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> getBooksByLocation(String city, String pincode) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final books = await BookApiService.getBooksByLocation(city, pincode);
      state = state.copyWith(isLoading: false, books: books);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> bookBook(BookBookingRequest request) async {
    state = state.copyWith(isBookingLoading: true, bookingError: null);

    try {
      final response = await BookApiService.bookBook(request);
      state = state.copyWith(
        isBookingLoading: false,
        bookingResponse: response,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isBookingLoading: false,
        bookingError: e.toString(),
      );
      return false;
    }
  }

  // Per-book booking methods
  Future<bool> bookBookForSpecificBook(
    BookBookingRequest request,
    String bookId,
  ) async {
    // Set loading state for specific book
    final newLoadingStates = Map<String, bool>.from(state.bookingLoadingStates);
    newLoadingStates[bookId] = true;

    // Clear any existing error/response for this book
    final newErrors = Map<String, String>.from(state.bookingErrors);
    final newResponses = Map<String, BookBookingResponse>.from(
      state.bookingResponses,
    );
    newErrors.remove(bookId);
    newResponses.remove(bookId);

    state = state.copyWith(
      bookingLoadingStates: newLoadingStates,
      bookingErrors: newErrors,
      bookingResponses: newResponses,
    );

    try {
      final response = await BookApiService.bookBook(request);

      // Update state with success
      final updatedLoadingStates = Map<String, bool>.from(
        state.bookingLoadingStates,
      );
      final updatedResponses = Map<String, BookBookingResponse>.from(
        state.bookingResponses,
      );
      updatedLoadingStates[bookId] = false;
      updatedResponses[bookId] = response;

      state = state.copyWith(
        bookingLoadingStates: updatedLoadingStates,
        bookingResponses: updatedResponses,
      );
      return true;
    } catch (e) {
      // Update state with error
      final updatedLoadingStates = Map<String, bool>.from(
        state.bookingLoadingStates,
      );
      final updatedErrors = Map<String, String>.from(state.bookingErrors);
      updatedLoadingStates[bookId] = false;
      updatedErrors[bookId] = e.toString();

      state = state.copyWith(
        bookingLoadingStates: updatedLoadingStates,
        bookingErrors: updatedErrors,
      );
      return false;
    }
  }

  Future<void> getBuyerBookings(String buyerId) async {
    state = state.copyWith(
      isBuyerBookingsLoading: true,
      buyerBookingsError: null,
    );

    try {
      final bookings = await BookApiService.getBuyerBookings(buyerId);
      state = state.copyWith(
        isBuyerBookingsLoading: false,
        buyerBookings: bookings,
      );
    } catch (e) {
      state = state.copyWith(
        isBuyerBookingsLoading: false,
        buyerBookingsError: e.toString(),
      );
    }
  }

  void clearError() {
    print("Error cleared");
    state = state.copyWith(error: null);
  }

  void clearBookingError() {
    print("Booking error cleared");
    state = state.copyWith(bookingError: null);
  }

  void clearResponse() {
    print("Response cleared");
    state = state.copyWith(response: null);
  }

  void clearBookingResponse() {
    print("Booking response cleared");
    state = state.copyWith(bookingResponse: null);
  }

  void clearBuyerBookingsError() {
    print("Buyer bookings error cleared");
    state = state.copyWith(buyerBookingsError: null);
  }

  void clearBookingErrorForBook(String bookId) {
    final newErrors = Map<String, String>.from(state.bookingErrors);
    newErrors.remove(bookId);
    state = state.copyWith(bookingErrors: newErrors);
  }

  void clearBookingResponseForBook(String bookId) {
    final newResponses = Map<String, BookBookingResponse>.from(
      state.bookingResponses,
    );
    newResponses.remove(bookId);
    state = state.copyWith(bookingResponses: newResponses);
  }

  // Function to accept a booking
  Future<bool> acceptBooking(String bookingId) async {
    final url = Uri.parse(
      'http://tourpicker.sohail.codes/api/books/bookings/$bookingId',
    );

    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"action": "accepted"}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Success
        return true;
      } else {
        print("Failed: ${response.statusCode} ${response.body}");
        return false;
      }
    } catch (e) {
      print("Error: $e");
      return false;
    }
  }
}

// Provider
final bookProvider = StateNotifierProvider<BookNotifier, BookState>((ref) {
  return BookNotifier();
});
