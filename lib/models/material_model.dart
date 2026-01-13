// Material Request Model for uploading materials
class MaterialRequest {
  final String? className;
  final String subject;
  final String topic;
  final String type;
  final String title;
  final String description;
  final String contentType;
  final String? youtubeLink;
  final List<String>? allowedStudents;

  MaterialRequest({
    this.className,
    required this.subject,
    required this.topic,
    required this.type,
    required this.title,
    required this.description,
    required this.contentType,
    this.youtubeLink,
    this.allowedStudents,
  });

  Map<String, dynamic> toJson() {
    return {
      'className': className,
      'subject': subject,
      'topic': topic,
      'type': type,
      'title': title,
      'description': description,
      'contentType': contentType,
      'youtubeLink': youtubeLink,
      'allowedStudents': allowedStudents,
    };
  }
}

// Material Response Model for upload response
class MaterialResponse {
  final bool success;
  final String message;
  final MaterialModel? material;

  MaterialResponse({
    required this.success,
    required this.message,
    this.material,
  });

  factory MaterialResponse.fromJson(Map<String, dynamic> json) {
    return MaterialResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      material: json['material'] != null
          ? MaterialModel.fromJson(json['material'])
          : null,
    );
  }
}

// Materials List Response Model for fetching materials list
class MaterialsListResponse {
  final bool success;
  final String message;
  final String? subscription;
  final int? count;
  final List<MaterialModel> materials;

  MaterialsListResponse({
    required this.success,
    required this.message,
    this.subscription,
    this.count,
    required this.materials,
  });

  factory MaterialsListResponse.fromJson(Map<String, dynamic> json) {
    try {
      print("🏗️ === PARSING MATERIALS LIST RESPONSE ===");
      print("📄 Raw JSON Keys: ${json.keys.toList()}");
      print("✅ Success: ${json['success']}");
      print("📝 Message: ${json['message']}");
      print("🔒 Subscription: ${json['subscription']}");
      print("📊 Count: ${json['count']}");

      List<MaterialModel> materialsList = [];

      if (json['materials'] is List) {
        final materialsData = json['materials'] as List<dynamic>;
        print("📚 Processing ${materialsData.length} materials...");

        for (int i = 0; i < materialsData.length; i++) {
          try {
            final material = MaterialModel.fromJson(materialsData[i]);
            materialsList.add(material);
            print("✅ Material $i parsed: ${material.title}");
          } catch (e) {
            print("❌ Error parsing material $i: $e");
            print("📄 Raw material data: ${materialsData[i]}");
          }
        }
      }

      print("🎯 Final materials count: ${materialsList.length}");
      print("🏁 === END PARSING MATERIALS LIST RESPONSE ===");

      return MaterialsListResponse(
        success: json['success'] ?? true,
        message: json['message']?.toString() ?? '',
        subscription: json['subscription']?.toString(),
        count: json['count'] as int?,
        materials: materialsList,
      );
    } catch (e) {
      print("💥 Error in MaterialsListResponse.fromJson: $e");
      print("📄 Raw JSON: $json");
      rethrow;
    }
  }
}

// Single Material Response Model
class SingleMaterialResponse {
  final bool success;
  final String message;
  final MaterialModel? material;

  SingleMaterialResponse({
    required this.success,
    required this.message,
    this.material,
  });

  factory SingleMaterialResponse.fromJson(Map<String, dynamic> json) {
    return SingleMaterialResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      material: json['material'] != null
          ? MaterialModel.fromJson(json['material'])
          : null,
    );
  }
}

// Stream Material Response Model for the new API
class StreamMaterialResponse {
  final bool success;
  final int count;
  final List<StreamMaterialModel> materials;

  StreamMaterialResponse({
    required this.success,
    required this.count,
    required this.materials,
  });

  factory StreamMaterialResponse.fromJson(Map<String, dynamic> json) {
    return StreamMaterialResponse(
      success: json['success'] ?? false,
      count: json['count'] ?? 0,
      materials:
          (json['materials'] as List<dynamic>?)
              ?.map((item) => StreamMaterialModel.fromJson(item))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'count': count,
      'materials': materials.map((material) => material.toJson()).toList(),
    };
  }
}

// Teacher Model
class TeacherInfo {
  final String id;
  final String name;

  TeacherInfo({required this.id, required this.name});

  factory TeacherInfo.fromJson(Map<String, dynamic> json) {
    return TeacherInfo(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Teacher',
    );
  }

  Map<String, dynamic> toJson() {
    return {'_id': id, 'name': name};
  }
}

// Main Material Model
class MaterialModel {
  final String id;
  final String? className;
  final String subject;
  final String topic;
  final String type;
  final String title;
  final String description;
  final String contentType;
  final String? videoUrl;
  final String? pdfUrl;
  final String? documentUrl;
  final String? youtubeLink;
  final List<String>? allowedStudents;
  final TeacherInfo? teacher;
  final bool? locked;
  final DateTime createdAt;
  final DateTime updatedAt;

  MaterialModel({
    required this.id,
    this.className,
    required this.subject,
    required this.topic,
    required this.type,
    required this.title,
    required this.description,
    required this.contentType,
    this.videoUrl,
    this.pdfUrl,
    this.documentUrl,
    this.youtubeLink,
    this.allowedStudents,
    this.teacher,
    this.locked,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MaterialModel.fromJson(Map<String, dynamic> json) {
    return MaterialModel(
      id: json['_id']?.toString() ?? '',
      className: json['className']?.toString(),
      subject: json['subject']?.toString() ?? '',
      topic: json['topic']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      contentType: json['contentType']?.toString() ?? '',
      videoUrl: json['videoUrl']?.toString(),
      pdfUrl: json['pdfUrl']?.toString(),
      documentUrl: json['documentUrl']?.toString(),
      youtubeLink: json['youtubeLink']?.toString(),
      allowedStudents: json['allowedStudents'] != null
          ? List<String>.from(json['allowedStudents'])
          : null,
      teacher: json['teacher'] is Map<String, dynamic>
          ? TeacherInfo.fromJson(json['teacher'])
          : null,

      locked: json['locked'] as bool?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'className': className,
      'subject': subject,
      'topic': topic,
      'type': type,
      'title': title,
      'description': description,
      'contentType': contentType,
      'videoUrl': videoUrl,
      'pdfUrl': pdfUrl,
      'documentUrl': documentUrl,
      'youtubeLink': youtubeLink,
      'allowedStudents': allowedStudents,
      'teacher': teacher?.toJson(),
      'locked': locked,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

// Stream Material Model for the new API
class StreamMaterialModel {
  final String id;
  final LivestreamInfo? livestreamId;
  final String materialType;
  final String fileUrl;
  final DateTime createdAt;

  StreamMaterialModel({
    required this.id,
    this.livestreamId,
    required this.materialType,
    required this.fileUrl,
    required this.createdAt,
  });

  factory StreamMaterialModel.fromJson(Map<String, dynamic> json) {
    return StreamMaterialModel(
      id: json['_id']?.toString() ?? '',
      livestreamId: json['livestreamId'] != null
          ? LivestreamInfo.fromJson(json['livestreamId'])
          : null,
      materialType: json['materialType']?.toString() ?? '',
      fileUrl: json['fileUrl']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'livestreamId': livestreamId?.toJson(),
      'materialType': materialType,
      'fileUrl': fileUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

// Livestream Info Model for nested data
class LivestreamInfo {
  final String id;
  final String description;
  final String title;

  LivestreamInfo({
    required this.id,
    required this.description,
    required this.title,
  });

  factory LivestreamInfo.fromJson(Map<String, dynamic> json) {
    return LivestreamInfo(
      id: json['_id']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'_id': id, 'description': description, 'title': title};
  }
}
