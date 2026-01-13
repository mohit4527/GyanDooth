class StudentDashboard {
  final String message;
  final String avgScore;
  final List<RecentTest> recentTests;
  final BooksSummary books;
  final List<UpcomingPayment> upcomingPayments;

  StudentDashboard({
    required this.message,
    required this.avgScore,
    required this.recentTests,
    required this.books,
    required this.upcomingPayments,
  });

  factory StudentDashboard.fromJson(Map<String, dynamic> json) {
    return StudentDashboard(
      message: json['message'] ?? '',
      avgScore: json['avgScore']?.toString() ?? '0.00',
      recentTests:
          (json['recentTests'] as List<dynamic>?)
              ?.map((test) => RecentTest.fromJson(test))
              .toList() ??
          [],
      books: BooksSummary.fromJson(json['books'] ?? {}),
      upcomingPayments:
          (json['upcomingPayments'] as List<dynamic>?)
              ?.map((payment) => UpcomingPayment.fromJson(payment))
              .toList() ??
          [],
    );
  }
}

class RecentTest {
  final String testId;
  final String testTitle;
  final String teacherName;
  final DateTime date;
  final int? score;
  final String? remarks;

  RecentTest({
    required this.testId,
    required this.testTitle,
    required this.teacherName,
    required this.date,
    this.score,
    this.remarks,
  });

  factory RecentTest.fromJson(Map<String, dynamic> json) {
    return RecentTest(
      testId: json['testId'] ?? '',
      testTitle: json['testTitle'] ?? '',
      teacherName: json['teacherName'] ?? '',
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      score: json['score'],
      remarks: json['remarks'],
    );
  }
}

class BooksSummary {
  final List<BookTransaction> bought;
  final List<BookTransaction> sold;

  BooksSummary({required this.bought, required this.sold});

  factory BooksSummary.fromJson(Map<String, dynamic> json) {
    return BooksSummary(
      bought:
          (json['bought'] as List<dynamic>?)
              ?.map((book) => BookTransaction.fromJson(book))
              .toList() ??
          [],
      sold:
          (json['sold'] as List<dynamic>?)
              ?.map((book) => BookTransaction.fromJson(book))
              .toList() ??
          [],
    );
  }
}

class BookTransaction {
  final String id;
  final BookInfo book;
  final String buyerType;
  final String buyerId;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  BookTransaction({
    required this.id,
    required this.book,
    required this.buyerType,
    required this.buyerId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BookTransaction.fromJson(Map<String, dynamic> json) {
    return BookTransaction(
      id: json['_id'] ?? '',
      book: BookInfo.fromJson(json['book'] ?? {}),
      buyerType: json['buyerType'] ?? '',
      buyerId: json['buyerId'] ?? '',
      status: json['status'] ?? '',
      createdAt: DateTime.parse(
        json['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updatedAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }
}

class BookInfo {
  final String id;
  final String title;
  final String author;
  final int price;

  BookInfo({
    required this.id,
    required this.title,
    required this.author,
    required this.price,
  });

  factory BookInfo.fromJson(Map<String, dynamic> json) {
    return BookInfo(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      price: json['price'] ?? 0,
    );
  }
}

class UpcomingPayment {
  final String id;
  final String description;
  final int amount;
  final DateTime dueDate;

  UpcomingPayment({
    required this.id,
    required this.description,
    required this.amount,
    required this.dueDate,
  });

  factory UpcomingPayment.fromJson(Map<String, dynamic> json) {
    return UpcomingPayment(
      id: json['id'] ?? '',
      description: json['description'] ?? '',
      amount: json['amount'] ?? 0,
      dueDate: DateTime.parse(
        json['dueDate'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }
}
