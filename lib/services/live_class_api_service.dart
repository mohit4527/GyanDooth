import 'dart:convert';
import 'package:gyan_dooth/services/session_manager.dart';
import 'package:http/http.dart' as http;
import '../models/live_class_model.dart';

class LiveClassApiService {
  static const String _url = 'http://tourpicker.sohail.codes/live-classes';

  static Future<LiveClassResponse> createLiveClass(
    LiveClassRequest request,
  ) async {
    final String? token = await SessionManager.getUserToken();

    final response = await http.post(
      Uri.parse(_url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return LiveClassResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create live class: ${response.body}');
    }
  }
}
