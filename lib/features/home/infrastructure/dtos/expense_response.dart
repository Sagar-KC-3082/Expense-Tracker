class ExpenseResponse {
  final String id;
  final double amount;
  final String category;
  final DateTime date;
  final String? note;

  ExpenseResponse({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
    this.note,
  });

  factory ExpenseResponse.fromJson(Map<String, dynamic> json) {
    return ExpenseResponse(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      date: DateTime.parse(json['date'] as String),
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'note': note,
    };
  }
}

class FailureResponse {
  final String message;

  FailureResponse({required this.message});

  factory FailureResponse.fromJson(Map<String, dynamic> json) {
    return FailureResponse(
      message: json['message'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'message': message,
    };
  }
}
