import 'dart:convert';

BookingResponse bookingResponseFromJson(String str) =>
    BookingResponse.fromJson(json.decode(str));

String bookingResponseToJson(BookingResponse data) =>
    json.encode(data.toJson());

class BookingResponse {
  final List<BookingRequest>? requests;

  BookingResponse({this.requests});

  factory BookingResponse.fromJson(Map<String, dynamic> json) =>
      BookingResponse(
        requests: json["requests"] == null
            ? []
            : List<BookingRequest>.from(
                json["requests"].map((x) => BookingRequest.fromJson(x)),
              ),
      );

  Map<String, dynamic> toJson() => {
    "requests": requests == null
        ? []
        : List<dynamic>.from(requests!.map((x) => x.toJson())),
  };
}

class BookingRequest {
  final String? id;
  final Book? book;
  final String? buyerType;
  final String? buyerId;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int? v;

  BookingRequest({
    this.id,
    this.book,
    this.buyerType,
    this.buyerId,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.v,
  });

  factory BookingRequest.fromJson(Map<String, dynamic> json) => BookingRequest(
    id: json["_id"],
    book: json["book"] != null ? Book.fromJson(json["book"]) : null,
    buyerType: json["buyerType"],
    buyerId: json["buyerId"],
    status: json["status"],
    createdAt: json["createdAt"] != null
        ? DateTime.parse(json["createdAt"])
        : null,
    updatedAt: json["updatedAt"] != null
        ? DateTime.parse(json["updatedAt"])
        : null,
    v: json["__v"],
  );

  Map<String, dynamic> toJson() => {
    "_id": id,
    "book": book?.toJson(),
    "buyerType": buyerType,
    "buyerId": buyerId,
    "status": status,
    "createdAt": createdAt?.toIso8601String(),
    "updatedAt": updatedAt?.toIso8601String(),
    "__v": v,
  };
}

class Book {
  final String? id;
  final String? title;
  final int? price;
  final List<String>? images;
  final Location? location;

  Book({this.id, this.title, this.price, this.images, this.location});

  factory Book.fromJson(Map<String, dynamic> json) => Book(
    id: json["_id"],
    title: json["title"],
    price: json["price"],
    images: json["images"] == null
        ? []
        : List<String>.from(json["images"].map((x) => x)),
    location: json["location"] != null
        ? Location.fromJson(json["location"])
        : null,
  );

  Map<String, dynamic> toJson() => {
    "_id": id,
    "title": title,
    "price": price,
    "images": images == null ? [] : List<dynamic>.from(images!.map((x) => x)),
    "location": location?.toJson(),
  };
}

class Location {
  final String? city;
  final String? pincode;

  Location({this.city, this.pincode});

  factory Location.fromJson(Map<String, dynamic> json) =>
      Location(city: json["city"], pincode: json["pincode"]);

  Map<String, dynamic> toJson() => {"city": city, "pincode": pincode};
}
