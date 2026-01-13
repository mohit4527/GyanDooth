import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/notice_model.dart';

class NoticeApiService {
  static const String baseUrl = "http://tourpicker.sohail.codes/api";

  static Future<NoticeResponse> getNotices({
    required String boardId,
    required String classId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/notice?boardId=$boardId&classId=$classId"),
        headers: {"Content-Type": "application/json"},
      );

      print("notice response----: ${jsonDecode(response.body)}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return NoticeResponse.fromJson(jsonData);
      } else {
        throw Exception("Failed to fetch notices: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Network error: ${e.toString()}");
    }
  }
}
