class ExpenseRequest {
  final double amount;
  final String category;
  final DateTime date;
  final String? note;

  ExpenseRequest({
    required this.amount,
    required this.category,
    required this.date,
    this.note,
  });

  factory ExpenseRequest.fromJson(Map<String, dynamic> json) {
    return ExpenseRequest(
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      date: DateTime.parse(json['date'] as String),
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'note': note,
    };
  }
}
