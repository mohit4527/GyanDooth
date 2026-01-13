import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/material_model.dart';

class MaterialApiService {
  static const String baseUrl = "http://tourpicker.sohail.codes/api";

  static Future<MaterialResponse> uploadMaterial(
    MaterialRequest request,
    String token,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/materials"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: json.encode(request.toJson()),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return MaterialResponse.fromJson(jsonData);
      } else {
        throw Exception("Failed to upload material: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Network error: ${e.toString()}");
    }
  }

  static Future<MaterialResponse> uploadMaterialWithFiles({
    required MaterialRequest request,
    required String token,
    File? videoFile,
    File? pdfFile,
  }) async {
    try {
      print("🚀 === STARTING MATERIAL UPLOAD ===");
      print("📍 API Endpoint: $baseUrl/materials");
      print("📋 Request Details:");
      print("   Class: ${request.className}");
      print("   Subject: ${request.subject}");
      print("   Topic: ${request.topic}");
      print("   Type: ${request.type}");
      print("   Title: ${request.title}");
      print("   YouTube Link: ${request.youtubeLink}");
      print("   Video File: ${videoFile?.path}");
      print("   PDF File: ${pdfFile?.path}");

      var uri = Uri.parse("$baseUrl/materials");
      var multipartRequest = http.MultipartRequest('POST', uri);

      // Add headers
      multipartRequest.headers['Authorization'] = 'Bearer $token';

      // Add text fields
      if (request.className != null && request.className!.isNotEmpty) {
        multipartRequest.fields['className'] = request.className!;
        print("✅ Class added: ${request.className}");
      }
      multipartRequest.fields['subject'] = request.subject;
      multipartRequest.fields['topic'] = request.topic;
      multipartRequest.fields['type'] = request.type;
      multipartRequest.fields['title'] = request.title;
      multipartRequest.fields['description'] = request.description;
      multipartRequest.fields['contentType'] = request.contentType;

      // Add YouTube link if provided
      if (request.youtubeLink != null && request.youtubeLink!.isNotEmpty) {
        multipartRequest.fields['youtubeLink'] = request.youtubeLink!;
        print("✅ YouTube link added: ${request.youtubeLink}");
      }

      if (request.allowedStudents != null &&
          request.allowedStudents!.isNotEmpty) {
        multipartRequest.fields['allowedStudents'] = json.encode(
          request.allowedStudents,
        );
      }

      // Add video file if provided
      if (videoFile != null) {
        var videoStream = http.ByteStream(videoFile.openRead());
        var videoLength = await videoFile.length();
        var videoMultipart = http.MultipartFile(
          'video',
          videoStream,
          videoLength,
          filename:
              'video_${DateTime.now().millisecondsSinceEpoch}.${videoFile.path.split('.').last}',
        );
        multipartRequest.files.add(videoMultipart);
      }

      // Add PDF file if provided
      if (pdfFile != null) {
        var pdfStream = http.ByteStream(pdfFile.openRead());
        var pdfLength = await pdfFile.length();
        var pdfMultipart = http.MultipartFile(
          'pdf',
          pdfStream,
          pdfLength,
          filename:
              'pdf_${DateTime.now().millisecondsSinceEpoch}.${pdfFile.path.split('.').last}',
        );
        multipartRequest.files.add(pdfMultipart);
      }

      var response = await multipartRequest.send();
      var responseData = await response.stream.bytesToString();

      print("📊 Upload Response Status: ${response.statusCode}");
      print("📋 Upload Response Data: $responseData");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> jsonData = json.decode(responseData);
        print("✅ Material uploaded successfully!");
        return MaterialResponse.fromJson(jsonData);
      } else {
        print("❌ Upload failed with status: ${response.statusCode}");
        print("❌ Error response: $responseData");
        throw Exception(
          "Failed to upload material: ${response.statusCode} - $responseData",
        );
      }
    } catch (e) {
      print("💥 Upload Error: ${e.toString()}");
      throw Exception("Network error: ${e.toString()}");
    }
  }

  static Future<MaterialsListResponse> getMaterials(String token) async {
    try {
      print("🔍 === FETCHING MATERIALS FROM API ===");
      print("📍 API Endpoint: $baseUrl/materials/students");
      print("🔑 Token length: ${token.length}");

      final response = await http.get(
        Uri.parse("$baseUrl/materials/students"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      print("📊 Response Status Code: ${response.statusCode}");
      print("📋 Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.isEmpty) {
          print("⚠️ Empty response body, returning empty materials list");
          return MaterialsListResponse(
            success: true,
            message: "No materials found",
            materials: [],
            subscription: 'inactive',
          );
        }

        final Map<String, dynamic> jsonData = json.decode(responseBody);
        print("✅ JSON Data parsed successfully");
        print("📄 Raw JSON structure: ${jsonData.keys.toList()}");
        print("📄 Materials data type: ${jsonData['materials'].runtimeType}");
        print("📄 Materials count: ${jsonData['materials']?.length ?? 0}");

        return MaterialsListResponse.fromJson(jsonData);
      } else if (response.statusCode == 401) {
        print("🚫 Unauthorized - Token may be invalid");
        throw Exception("Unauthorized access. Please login again.");
      } else {
        print("❌ API Error: ${response.statusCode} - ${response.body}");
        throw Exception("Server error: ${response.statusCode}");
      }
    } catch (e) {
      print("💥 Network Error: ${e.toString()}");
      print("🔍 Error Type: ${e.runtimeType}");
      if (e is FormatException) {
        print("📄 JSON Format Error - Response may not be valid JSON");
        throw Exception("Invalid server response format");
      }
      throw Exception("Network error: ${e.toString()}");
    }
  }

  static Future<MaterialsListResponse> getMaterialsBySubject(
    String subject,
    String topics,
    String token,
  ) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/materials/students?subject=$subject&topic=$topics"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      print("Fetching materials response---: ${jsonDecode(response.body)}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return MaterialsListResponse.fromJson(jsonData);
      } else {
        throw Exception(
          "Failed to fetch materials by subject: ${response.statusCode}",
        );
      }
    } catch (e) {
      throw Exception("Network error: ${e.toString()}");
    }
  }

  static Future<SingleMaterialResponse> getMaterialById(
    String materialId,
    String token,
  ) async {
    try {
      print("🎬 === FETCHING INDIVIDUAL MATERIAL ===");
      print("📍 API Endpoint: $baseUrl/materials/students/$materialId");
      print("🔑 Token length: ${token.length}");

      final response = await http.get(
        Uri.parse("$baseUrl/materials/students/$materialId"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      print("📊 Individual Material Response Status: ${response.statusCode}");
      print("📋 Individual Material Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return SingleMaterialResponse.fromJson(jsonData);
      } else {
        throw Exception("Failed to fetch material: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Network error: ${e.toString()}");
    }
  }

  // Try alternative endpoint for video streaming
  static Future<String?> getVideoStreamUrl(
    String materialId,
    String token,
  ) async {
    try {
      print("🎬 === TRYING VIDEO STREAM ENDPOINT ===");
      print("📍 Stream Endpoint: $baseUrl/materials/stream/$materialId");

      final response = await http.get(
        Uri.parse("$baseUrl/materials/stream/$materialId"),
        headers: {"Authorization": "Bearer $token"},
      );

      print("📊 Stream Response Status: ${response.statusCode}");
      print("📋 Stream Response Headers: ${response.headers}");

      if (response.statusCode == 200) {
        // If this endpoint returns the video URL or redirects to video
        if (response.headers['content-type']?.contains('video') == true) {
          return "$baseUrl/materials/stream/$materialId";
        } else {
          // Try to parse JSON response for video URL
          try {
            final jsonData = json.decode(response.body);
            return jsonData['videoUrl'] ?? jsonData['streamUrl'];
          } catch (e) {
            print("📋 Stream response not JSON, assuming direct video URL");
            return "$baseUrl/materials/stream/$materialId";
          }
        }
      }
      return null;
    } catch (e) {
      print("💥 Stream endpoint error: ${e.toString()}");
      return null;
    }
  }

  // Get teacher's uploaded materials
  static Future<MaterialsListResponse> getTeacherMaterials(String token) async {
    try {
      print("🔍 === FETCHING TEACHER'S MATERIALS ===");
      print("📍 API Endpoint: $baseUrl/materials/teacher/my-materials");
      print("🔑 Token length: ${token.length}");

      final response = await http.get(
        Uri.parse("$baseUrl/materials/teacher/my-materials"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      print("📊 Response Status Code: ${response.statusCode}");
      print("📋 Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.isEmpty) {
          print("⚠️ Empty response body, returning empty materials list");
          return MaterialsListResponse(
            success: true,
            message: "No materials found",
            materials: [],
          );
        }

        final Map<String, dynamic> jsonData = json.decode(responseBody);
        print("✅ Teacher materials fetched successfully");
        return MaterialsListResponse.fromJson(jsonData);
      } else if (response.statusCode == 401) {
        print("🚫 Unauthorized - Token may be invalid");
        throw Exception("Unauthorized access. Please login again.");
      } else {
        throw Exception("Failed to fetch materials: ${response.statusCode}");
      }
    } catch (e) {
      print("💥 Error fetching teacher materials: ${e.toString()}");
      throw Exception("Network error: ${e.toString()}");
    }
  }

  // Update material
  static Future<MaterialResponse> updateMaterial({
    required String materialId,
    required String token,
    String? className,
    String? subject,
    String? topic,
    String? title,
    String? description,
    String? youtubeLink,
    String? contentType,
    File? videoFile,
    File? pdfFile,
  }) async {
    try {
      print("🔄 === UPDATING MATERIAL ===");
      print("📍 API Endpoint: $baseUrl/materials/$materialId");
      print("🆔 Material ID: $materialId");

      var uri = Uri.parse("$baseUrl/materials/$materialId");
      var multipartRequest = http.MultipartRequest('PUT', uri);

      // Add headers
      multipartRequest.headers['Authorization'] = 'Bearer $token';

      // Add fields only if they are provided
      if (className != null) multipartRequest.fields['className'] = className;
      if (subject != null) multipartRequest.fields['subject'] = subject;
      if (topic != null) multipartRequest.fields['topic'] = topic;
      if (title != null) multipartRequest.fields['title'] = title;
      if (description != null)
        multipartRequest.fields['description'] = description;
      if (youtubeLink != null)
        multipartRequest.fields['youtubeLink'] = youtubeLink;
      if (contentType != null)
        multipartRequest.fields['contentType'] = contentType;

      // Add video file if provided
      if (videoFile != null) {
        var videoStream = http.ByteStream(videoFile.openRead());
        var videoLength = await videoFile.length();
        var videoMultipart = http.MultipartFile(
          'video',
          videoStream,
          videoLength,
          filename:
              'video_${DateTime.now().millisecondsSinceEpoch}.${videoFile.path.split('.').last}',
        );
        multipartRequest.files.add(videoMultipart);
        print("✅ Video file added for update");
      }

      // Add PDF file if provided
      if (pdfFile != null) {
        var pdfStream = http.ByteStream(pdfFile.openRead());
        var pdfLength = await pdfFile.length();
        var pdfMultipart = http.MultipartFile(
          'pdf',
          pdfStream,
          pdfLength,
          filename:
              'pdf_${DateTime.now().millisecondsSinceEpoch}.${pdfFile.path.split('.').last}',
        );
        multipartRequest.files.add(pdfMultipart);
        print("✅ PDF file added for update");
      }

      var response = await multipartRequest.send();
      var responseData = await response.stream.bytesToString();

      print("📊 Update Response Status: ${response.statusCode}");
      print("📋 Update Response Data: $responseData");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> jsonData = json.decode(responseData);
        print("✅ Material updated successfully!");
        return MaterialResponse.fromJson(jsonData);
      } else {
        print("❌ Update failed with status: ${response.statusCode}");
        throw Exception(
          "Failed to update material: ${response.statusCode} - $responseData",
        );
      }
    } catch (e) {
      print("💥 Update Error: ${e.toString()}");
      throw Exception("Network error: ${e.toString()}");
    }
  }

  // Delete material
  static Future<bool> deleteMaterial({
    required String materialId,
    required String token,
  }) async {
    try {
      print("🗑️ === DELETING MATERIAL ===");
      print("📍 API Endpoint: $baseUrl/materials/$materialId");
      print("🆔 Material ID: $materialId");

      final response = await http.delete(
        Uri.parse("$baseUrl/materials/$materialId"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      print("📊 Delete Response Status: ${response.statusCode}");
      print("📋 Delete Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 204) {
        print("✅ Material deleted successfully!");
        return true;
      } else {
        print("❌ Delete failed with status: ${response.statusCode}");
        throw Exception("Failed to delete material: ${response.statusCode}");
      }
    } catch (e) {
      print("💥 Delete Error: ${e.toString()}");
      throw Exception("Network error: ${e.toString()}");
    }
  }
}
