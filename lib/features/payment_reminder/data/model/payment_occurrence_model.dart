
import '../../../../shared/enums/payment_reminder/ocurrance_status.dart';

class PaymentOccurrenceModel {
  final String id;
  final String reminderId;

  final DateTime dueAt;

  final int amountMinor;
  final int paidMinor;

  final OccurrenceStatus status;

  final int? notificationId;
  final DateTime? notificationScheduledAt;

  final DateTime createdAt;

  const PaymentOccurrenceModel({
    required this.id,
    required this.reminderId,
    required this.dueAt,
    required this.amountMinor,
    this.paidMinor = 0,
    required this.status,
    this.notificationId,
    this.notificationScheduledAt,
    required this.createdAt,
  });

  int get remainingMinor =>
      (amountMinor - paidMinor).clamp(0, amountMinor);

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'reminder_id': reminderId,
      'due_at': dueAt.toIso8601String(),
      'amount_minor': amountMinor,
      'paid_minor': paidMinor,
      'status': status.name,
      'notification_id': notificationId,
      'notification_scheduled_at':
      notificationScheduledAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PaymentOccurrenceModel.fromMap(
      Map<String, Object?> map,
      ) {
    return PaymentOccurrenceModel(
      id: map['id'] as String,
      reminderId: map['reminder_id'] as String,
      dueAt: DateTime.parse(map['due_at'] as String),
      amountMinor: map['amount_minor'] as int,
      paidMinor: map['paid_minor'] as int,
      status: OccurrenceStatus.values.byName(
        map['status'] as String,
      ),
      notificationId: map['notification_id'] as int?,
      notificationScheduledAt:
      map['notification_scheduled_at'] == null
          ? null
          : DateTime.parse(
        map['notification_scheduled_at'] as String,
      ),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
