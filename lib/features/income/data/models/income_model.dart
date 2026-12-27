class IncomeModel {
  final String id;
  final DateTime dateAdded; // Date recorded in the app
  final DateTime earnedDate; // Actual date money was received
  final String source;
  final String description;
  final double amount;

  const IncomeModel({
    required this.id,
    required this.dateAdded,
    required this.earnedDate,
    required this.source,
    required this.description,
    required this.amount,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'dateAdded': dateAdded.toIso8601String(),
      'earnedDate': earnedDate.toIso8601String(),
      'source': source,
      'description': description,
      'amount': amount,
    };
  }

  factory IncomeModel.fromJson(Map<String, dynamic> json) {
    return IncomeModel(
      id: json['id'] as String,
      dateAdded: DateTime.parse(json['dateAdded']),
      earnedDate: DateTime.parse(
        json['earnedDate'] ?? json['dateAdded'],
      ),
      source: json['source'] ?? '',
      description: json['description'] ?? '',
      amount: (json['amount'] as num).toDouble(),
    );
  }

  IncomeModel copyWith({
    String? id,
    DateTime? dateAdded,
    DateTime? earnedDate,
    String? source,
    String? description,
    double? amount,
  }) {
    return IncomeModel(
      id: id ?? this.id,
      dateAdded: dateAdded ?? this.dateAdded,
      earnedDate: earnedDate ?? this.earnedDate,
      source: source ?? this.source,
      description: description ?? this.description,
      amount: amount ?? this.amount,
    );
  }
}