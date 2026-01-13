// lib/models/tution_model.dart

class TuitionLocation {
  final String address;
  final double lat;
  final double lng;

  TuitionLocation({
    required this.address,
    required this.lat,
    required this.lng,
  });

  factory TuitionLocation.fromJson(Map<String, dynamic> json) {
    return TuitionLocation(
      address: json['address'] ?? '',
      lat: (json['lat'] ?? 0).toDouble(),
      lng: (json['lng'] ?? 0).toDouble(),
    );
  }
}

class TuitionTeacher {
  final String id;
  final String name;
  final String phone;

  TuitionTeacher({
    required this.id,
    required this.name,
    required this.phone,
  });

  factory TuitionTeacher.fromJson(Map<String, dynamic> json) {
    return TuitionTeacher(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
    );
  }
}

class Tuition {
  final String id;
  final TuitionLocation location;
  final TuitionTeacher teacher;
  final String title;
  final String description;
  final String subject;
  final String className;
  final String board;
  final String medium;
  final DateTime startDate;
  final DateTime endDate;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final double price;
  final List<String> purchasedBy;
  final String mode;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double? distanceKm; // 🆕 Added distance field

  Tuition({
    required this.id,
    required this.location,
    required this.teacher,
    required this.title,
    required this.description,
    required this.subject,
    required this.className,
    required this.board,
    required this.medium,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.price,
    required this.purchasedBy,
    required this.mode,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.distanceKm, // 🆕 Optional distance
  });

  factory Tuition.fromJson(Map<String, dynamic> json) {
    return Tuition(
      id: json['_id'] ?? '',
      location: TuitionLocation.fromJson(json['location'] ?? {}),
      teacher: TuitionTeacher.fromJson(json['teacher'] ?? {}),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      subject: json['subject'] ?? '',
      className: json['className'] ?? '',
      board: json['board'] ?? '',
      medium: json['medium'] ?? '',
      startDate: DateTime.parse(json['startDate'] ?? DateTime.now().toIso8601String()),
      endDate: DateTime.parse(json['endDate'] ?? DateTime.now().toIso8601String()),
      startTime: json['startTime'] ?? '',
      endTime: json['endTime'] ?? '',
      durationMinutes: json['durationMinutes'] ?? 0,
      price: (json['price'] ?? 0).toDouble(),
      purchasedBy: List<String>.from(json['purchasedBy'] ?? []),
      mode: json['mode'] ?? '',
      isActive: json['isActive'] ?? false,
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
      distanceKm: json['distanceKm']?.toDouble(), // 🆕 Parse distance from backend if available
    );
  }

  // 🆕 Copy method to add distance
  Tuition copyWith({double? distanceKm}) {
    return Tuition(
      id: id,
      location: location,
      teacher: teacher,
      title: title,
      description: description,
      subject: subject,
      className: className,
      board: board,
      medium: medium,
      startDate: startDate,
      endDate: endDate,
      startTime: startTime,
      endTime: endTime,
      durationMinutes: durationMinutes,
      price: price,
      purchasedBy: purchasedBy,
      mode: mode,
      isActive: isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }
}

class TuitionResponse {
  final bool success;
  final int count;
  final List<Tuition> data;

  TuitionResponse({
    required this.success,
    required this.count,
    required this.data,
  });

  factory TuitionResponse.fromJson(Map<String, dynamic> json) {
    return TuitionResponse(
      success: json['success'] ?? false,
      count: json['count'] ?? 0,
      data: (json['data'] as List<dynamic>?)
              ?.map((item) => Tuition.fromJson(item))
              .toList() ??
          [],
    );
  }
}