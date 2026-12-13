
class PaymentTransactionModel {
  final String id;
  final String reminderId;
  final String? occurrenceId;

  final int amountMinor;
  final DateTime paymentDate;
  final String? note;

  final DateTime createdAt;

  const PaymentTransactionModel({
    required this.id,
    required this.reminderId,
    this.occurrenceId,
    required this.amountMinor,
    required this.paymentDate,
    this.note,
    required this.createdAt,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'reminder_id': reminderId,
      'occurrence_id': occurrenceId,
      'amount_minor': amountMinor,
      'payment_date': paymentDate.toIso8601String(),
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PaymentTransactionModel.fromMap(
      Map<String, Object?> map,
      ) {
    return PaymentTransactionModel(
      id: map['id'] as String,
      reminderId: map['reminder_id'] as String,
      occurrenceId: map['occurrence_id'] as String?,
      amountMinor: map['amount_minor'] as int,
      paymentDate: DateTime.parse(
        map['payment_date'] as String,
      ),
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
