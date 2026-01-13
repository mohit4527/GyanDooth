class BookingRequest {
  final String teacherId;
  final String type;
  final String date;
  final int fee;
  final String notes;
  final String time;
  final int duration;

  BookingRequest({
    required this.teacherId,
    required this.type,
    required this.date,
    required this.fee,
    required this.notes,
    required this.time,
    required this.duration,
  });

  Map<String, dynamic> toJson() {
    return {
      'teacherId': teacherId,
      'type': type,
      'date': date,
      'fee': fee,
      'notes': notes,
      'time': time,
      'duration': duration,
    };
  }
}

class BookingResponse {
  final String message;
  final Booking booking;

  BookingResponse({required this.message, required this.booking});

  factory BookingResponse.fromJson(Map<String, dynamic> json) {
    return BookingResponse(
      message: json['message'] ?? '',
      booking: Booking.fromJson(json['booking'] ?? {}),
    );
  }
}

class Booking {
  final String id;
  final String student;
  final String teacher;
  final String type;
  final String date;
  final String status;
  final int fee;
  final String notes;
  final String createdAt;
  final String updatedAt;

  Booking({
    required this.id,
    required this.student,
    required this.teacher,
    required this.type,
    required this.date,
    required this.status,
    required this.fee,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['_id'] ?? '',
      student: json['student'] ?? '',
      teacher: json['teacher'] ?? '',
      type: json['type'] ?? '',
      date: json['date'] ?? '',
      status: json['status'] ?? '',
      fee: json['fee'] ?? 0,
      notes: json['notes'] ?? '',
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }
}

class TeacherBookingsResponse {
  final String message;
  final int count;
  final List<TeacherBooking> bookings;

  TeacherBookingsResponse({
    required this.message,
    required this.count,
    required this.bookings,
  });

  factory TeacherBookingsResponse.fromJson(Map<String, dynamic> json) {
    return TeacherBookingsResponse(
      message: json['message'] ?? '',
      count: json['count'] ?? 0,
      bookings:
          (json['bookings'] as List<dynamic>?)
              ?.map((booking) => TeacherBooking.fromJson(booking))
              .toList() ??
          [],
    );
  }
}

class TeacherBooking {
  final String id;
  final Student student;
  final BookingTeacher? teacher; // Made optional as it may not be in response
  final String type;
  final String date;
  final String status;
  final int fee;
  final String notes;
  final String paymentStatus; // Added payment status
  final String createdAt;
  final String updatedAt;

  TeacherBooking({
    required this.id,
    required this.student,
    this.teacher,
    required this.type,
    required this.date,
    required this.status,
    required this.fee,
    required this.notes,
    required this.paymentStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TeacherBooking.fromJson(Map<String, dynamic> json) {
    return TeacherBooking(
      id: json['_id'] ?? '',
      student: Student.fromJson(json['student'] ?? {}),
      teacher: json['teacher'] != null
          ? BookingTeacher.fromJson(json['teacher'])
          : null,
      type: json['type'] ?? '',
      date:
          json['date'] ??
          json['createdAt'] ??
          '', // Use createdAt as fallback for date
      status: json['status'] ?? '',
      fee: json['fee'] ?? 0,
      notes: json['notes'] ?? '',
      paymentStatus: json['paymentStatus'] ?? 'pending',
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }
}

class Student {
  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String city;

  Student({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.city,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber:
          json['phoneNumber'] ??
          json['phone'] ??
          '', // Handle both 'phoneNumber' and 'phone'
      city: json['city'] ?? '',
    );
  }
}

class BookingTeacher {
  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String city;

  BookingTeacher({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.city,
  });

  factory BookingTeacher.fromJson(Map<String, dynamic> json) {
    return BookingTeacher(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      city: json['city'] ?? '',
    );
  }
}

// Student Bookings Models
class StudentBookingsResponse {
  final String message;
  final int count;
  final List<StudentBooking> bookings;

  StudentBookingsResponse({
    required this.message,
    required this.count,
    required this.bookings,
  });

  factory StudentBookingsResponse.fromJson(Map<String, dynamic> json) {
    return StudentBookingsResponse(
      message: json['message'] ?? '',
      count: json['count'] ?? 0,
      bookings:
          (json['bookings'] as List<dynamic>?)
              ?.map((booking) => StudentBooking.fromJson(booking))
              .toList() ??
          [],
    );
  }
}

class StudentBooking {
  final String id;
  final StudentBookingTeacher teacher;
  final String type;
  final String date;
  final String status;
  final int fee;
  final String notes;
  final String createdAt;
  final String updatedAt;

  StudentBooking({
    required this.id,
    required this.teacher,
    required this.type,
    required this.date,
    required this.status,
    required this.fee,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StudentBooking.fromJson(Map<String, dynamic> json) {
    return StudentBooking(
      id: json['_id'] ?? '',
      teacher: StudentBookingTeacher.fromJson(json['teacher'] ?? {}),
      type: json['type'] ?? '',
      date: json['date'] ?? '',
      status: json['status'] ?? '',
      fee: json['fee'] ?? 0,
      notes: json['notes'] ?? '',
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }
}

class StudentBookingTeacher {
  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String city;
  final List<String> subjects;
  final List<String> classes;
  final String medium;
  final List<String> mode;
  final int fee;

  StudentBookingTeacher({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.city,
    required this.subjects,
    required this.classes,
    required this.medium,
    required this.mode,
    required this.fee,
  });

  factory StudentBookingTeacher.fromJson(Map<String, dynamic> json) {
    return StudentBookingTeacher(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      city: json['city'] ?? '',
      subjects: List<String>.from(json['subjects'] ?? []),
      classes: List<String>.from(json['classes'] ?? []),
      medium: json['medium'] ?? '',
      mode: List<String>.from(json['mode'] ?? []),
      fee: json['fee'] ?? 0,
    );
  }

  // Helper methods to format lists as strings
  String get subjectsString => subjects.join(', ');
  String get classesString => classes.join(', ');
  String get modeString => mode.join(', ');
}

// Book Booking Models
class BookBookingRequest {
  final String bookId;
  final String buyerType;
  final String buyerId;

  BookBookingRequest({
    required this.bookId,
    required this.buyerType,
    required this.buyerId,
  });

  Map<String, dynamic> toJson() {
    return {'bookId': bookId, 'buyerType': buyerType, 'buyerId': buyerId};
  }
}

class BookBookingResponse {
  final String message;
  final BookBooking booking;

  BookBookingResponse({required this.message, required this.booking});

  factory BookBookingResponse.fromJson(Map<String, dynamic> json) {
    return BookBookingResponse(
      message: json['message'] ?? '',
      booking: BookBooking.fromJson(json['booking'] ?? {}),
    );
  }
}

class BookBooking {
  final String id;
  final String bookId;
  final String buyerType;
  final String buyerId;
  final String status;
  final String createdAt;
  final String updatedAt;

  BookBooking({
    required this.id,
    required this.bookId,
    required this.buyerType,
    required this.buyerId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BookBooking.fromJson(Map<String, dynamic> json) {
    return BookBooking(
      id: json['_id'] ?? '',
      bookId: json['bookId'] ?? '',
      buyerType: json['buyerType'] ?? '',
      buyerId: json['buyerId'] ?? '',
      status: json['status'] ?? '',
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }
}

class BookBuyerBookingsResponse {
  final List<BookBuyerBooking> bookings;

  BookBuyerBookingsResponse({required this.bookings});

  factory BookBuyerBookingsResponse.fromJson(Map<String, dynamic> json) {
    return BookBuyerBookingsResponse(
      bookings:
          (json['bookings'] as List<dynamic>?)
              ?.map((booking) => BookBuyerBooking.fromJson(booking))
              .toList() ??
          [],
    );
  }
}

class BookBuyerBooking {
  final String id;
  final BookingBook book;
  final String buyerType;
  final String buyerId;
  final String status;
  final String createdAt;
  final String updatedAt;

  BookBuyerBooking({
    required this.id,
    required this.book,
    required this.buyerType,
    required this.buyerId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BookBuyerBooking.fromJson(Map<String, dynamic> json) {
    return BookBuyerBooking(
      id: json['_id'] ?? '',
      book: BookingBook.fromJson(json['book'] ?? {}),
      buyerType: json['buyerType'] ?? '',
      buyerId: json['buyerId'] ?? '',
      status: json['status'] ?? '',
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }
}

class BookingBook {
  final String id;
  final String title;
  final int price;
  final List<String> images;
  final String sellerType;
  final String sellerId;
  final BookLocation location;

  BookingBook({
    required this.id,
    required this.title,
    required this.price,
    required this.images,
    required this.sellerType,
    required this.sellerId,
    required this.location,
  });

  factory BookingBook.fromJson(Map<String, dynamic> json) {
    return BookingBook(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      price: json['price'] ?? 0,
      images:
          (json['images'] as List<dynamic>?)
              ?.map((image) => image.toString())
              .toList() ??
          [],
      sellerType: json['sellerType'] ?? '',
      sellerId: json['sellerId'] ?? '',
      location: BookLocation.fromJson(json['location'] ?? {}),
    );
  }
}

class BookLocation {
  final String city;
  final String pincode;

  BookLocation({required this.city, required this.pincode});

  factory BookLocation.fromJson(Map<String, dynamic> json) {
    return BookLocation(
      city: json['city'] ?? '',
      pincode: json['pincode'] ?? '',
    );
  }
}
