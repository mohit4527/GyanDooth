import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/book_model.dart';
import '../models/booking_model.dart';
import '../const/AppConst.dart';
import 'session_manager.dart';

class BookApiService {
  static const String baseUrl = AppConst.apiBaseUrl;

  static Future<BookResponse> postBook(BookRequest request) async {
    try {
      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      var uri = Uri.parse('$baseUrl/books');
      var multipartRequest = http.MultipartRequest('POST', uri);

      // Add headers
      multipartRequest.headers['Authorization'] = 'Bearer $token';

      // Add form fields
      multipartRequest.fields.addAll(request.toFormData());

      // Add images if any
      if (request.imagePaths != null && request.imagePaths!.isNotEmpty) {
        for (String imagePath in request.imagePaths!) {
          if (File(imagePath).existsSync()) {
            multipartRequest.files.add(
              await http.MultipartFile.fromPath('images', imagePath),
            );
          }
        }
      }

      final streamedResponse = await multipartRequest.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = jsonDecode(response.body);

      print("postBook Response Status: ${response.statusCode}");
      print("postBook Response Body: ${response.body}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        return BookResponse.fromJson(responseData);
      } else {
        throw Exception(responseData['message'] ?? 'Failed to post book');
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }

  static Future<List<Book>> getAllBooks() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/books'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: AppConst.timeoutDuration));

      if (response.statusCode == 200) {
        final List<dynamic> responseData = jsonDecode(response.body);
        return responseData.map((json) => Book.fromJson(json)).toList();
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to fetch books');
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }

  static Future<List<Book>> getBooksByLocation(
    String city,
    String pincode,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/books?city=$city&pincode=$pincode'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: AppConst.timeoutDuration));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        List<dynamic> booksJson = responseData['books'] ?? [];
        return booksJson.map((json) => Book.fromJson(json)).toList();
      } else {
        throw Exception(responseData['message'] ?? 'Failed to fetch books');
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }

  static Future<BookBookingResponse> bookBook(
    BookBookingRequest request,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/books/bookings'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(request.toJson()),
          )
          .timeout(const Duration(seconds: AppConst.timeoutDuration));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return BookBookingResponse.fromJson(responseData);
      } else {
        throw Exception(responseData['message'] ?? 'Failed to book book');
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }

  /* static Future<SellerBookingsResponse> getSellerBookings(String sellerId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/books/bookings/seller/$sellerId'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: AppConst.timeoutDuration));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return SellerBookingsResponse.fromJson(responseData);
      } else {
        throw Exception(responseData['message'] ?? 'Failed to fetch seller bookings');
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }*/

  static Future<List<BookBuyerBooking>> getBuyerBookings(String buyerId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/books/bookings/buyer/$buyerId'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: AppConst.timeoutDuration));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final bookingsResponse = BookBuyerBookingsResponse.fromJson(
          responseData,
        );
        return bookingsResponse.bookings;
      } else {
        throw Exception(
          responseData['message'] ?? 'Failed to fetch buyer bookings',
        );
      }
    } catch (e) {
      throw Exception('Network error: ${e.toString()}');
    }
  }
}
