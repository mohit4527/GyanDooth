class BookRequest {
  final String title;
  final String author;
  final int price;
  final String condition;
  final String description;
  final String category;
  final String city;
  final String pincode;
  final String sellerType;
  final String sellerId;
  final List<String>? imagePaths; // For local file paths

  BookRequest({
    required this.title,
    required this.author,
    required this.price,
    required this.condition,
    required this.description,
    required this.category,
    required this.city,
    required this.pincode,
    required this.sellerType,
    required this.sellerId,
    this.imagePaths,
  });

  Map<String, String> toFormData() {
    return {
      'title': title,
      'author': author,
      'price': price.toString(),
      'condition': condition,
      'description': description,
      'category': category,
      'city': city,
      'pincode': pincode,
      'sellerType': sellerType,
      'sellerId': sellerId,
    };
  }
}

class BookResponse {
  final String message;
  final Book book;

  BookResponse({required this.message, required this.book});

  factory BookResponse.fromJson(Map<String, dynamic> json) {
    return BookResponse(
      message: json['message'] ?? '',
      book: Book.fromJson(json['book'] ?? {}),
    );
  }
}

class Book {
  final String id;
  final String title;
  final String author;
  final int price;
  final String condition;
  final String description;
  final String category;
  final List<String> images;
  final bool available;
  final String sellerType;
  final String sellerId;
  final Location location;
  final String createdAt;
  final String updatedAt;

  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.price,
    required this.condition,
    required this.description,
    required this.category,
    required this.images,
    required this.available,
    required this.sellerType,
    required this.sellerId,
    required this.location,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      price: json['price'] ?? 0,
      condition: json['condition'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? '',
      images: List<String>.from(json['images'] ?? []),
      available: json['available'] ?? true,
      sellerType: json['sellerType'] ?? '',
      sellerId: json['sellerId'] ?? '',
      location: Location.fromJson(json['location'] ?? {}),
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }
}

class Location {
  final String city;
  final String pincode;

  Location({required this.city, required this.pincode});

  factory Location.fromJson(Map<String, dynamic> json) {
    return Location(city: json['city'] ?? '', pincode: json['pincode'] ?? '');
  }
}
