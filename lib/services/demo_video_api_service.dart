import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/demo_video_model.dart';

class DemoVideoApiService {
  static const String baseUrl = "http://tourpicker.sohail.codes/api";

  static Future<DemoVideoResponse> uploadDemoVideo({
    required DemoVideoRequest request,
    required String token,
    required File videoFile,
  }) async {
    try {
      var uri = Uri.parse("$baseUrl/teachers/demo");
      var multipartRequest = http.MultipartRequest('POST', uri);

      // ✅ Add Authorization header only
      multipartRequest.headers['Authorization'] = 'Bearer $token';
      // DO NOT manually set Content-Type here, http.MultipartRequest handles it

      // ✅ Add form fields (must be string values, just like curl --form)
      multipartRequest.fields['title'] = request.title;
      multipartRequest.fields['duration'] = request.duration;
      multipartRequest.fields['description'] = request.description;

      // ✅ Add video file
      var videoMultipart = await http.MultipartFile.fromPath(
        'video',
        videoFile.path,
        filename:
            'demo_${DateTime.now().millisecondsSinceEpoch}.${videoFile.path.split('.').last}',
      );
      multipartRequest.files.add(videoMultipart);

      // ✅ Send request
      var response = await multipartRequest.send();
      var responseData = await response.stream.bytesToString();

      print("response while uploading demo video: ${response.statusCode}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> jsonData = json.decode(responseData);
        return DemoVideoResponse.fromJson(jsonData);
      } else {
        throw Exception(
          "Failed to upload demo video: ${response.statusCode} - $responseData",
        );
      }
    } catch (e) {
      throw Exception("Network error: ${e.toString()}");
    }
  }

  static Future<DemoVideoListResponse> getDemoVideos(String token) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/teachers/demo"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return DemoVideoListResponse.fromJson(jsonData);
      } else {
        throw Exception("Failed to fetch demo videos: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Network error: ${e.toString()}");
    }
  }
}
