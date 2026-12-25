
class IncomeModel {
  final String id;
  final DateTime dateAdded;
  final String source;
  final String description;
  final double amount;

  const IncomeModel({
    required this.id,
    required this.dateAdded,
    required this.source,
    required this.description,
    required this.amount,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'dateAdded': dateAdded.toIso8601String(),
      'source': source,
      'description': description,
      'amount': amount,
    };
  }

  factory IncomeModel.fromJson(Map<String, dynamic> json) {
    return IncomeModel(
      id: json['id'] as String,
      dateAdded: DateTime.parse(json['dateAdded']),
      source: json['source'] ?? '',
      description: json['description'] ?? '',
      amount: (json['amount'] as num).toDouble(),
    );
  }

  IncomeModel copyWith({
    String? id,
    DateTime? dateAdded,
    String? source,
    String? description,
    double? amount,
  }) {
    return IncomeModel(
      id: id ?? this.id,
      dateAdded: dateAdded ?? this.dateAdded,
      source: source ?? this.source,
      description: description ?? this.description,
      amount: amount ?? this.amount,
    );
  }
}
