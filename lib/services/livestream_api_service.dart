import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/livestream_model.dart';

class LivestreamApiService {
  static const String _baseUrl =
      'https://tourpicker.sohail.codes/api/livestreams/all';

  static Future<LivestreamResponse> fetchLivestreams() async {
    final response = await http.get(
      Uri.parse(_baseUrl),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode == 200) {
      return LivestreamResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch livestreams: ${response.body}');
    }
  }
}
