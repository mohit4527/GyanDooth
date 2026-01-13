import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/material_model.dart';

class StreamMaterialApiService {
  static const String _baseUrl =
      'http://tourpicker.sohail.codes/api/streammaterial';

  static Future<StreamMaterialResponse> fetchStreamMaterials(
    String streamId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/$streamId'),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode == 200) {
      return StreamMaterialResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch stream materials: ${response.body}');
    }
  }
}
