
import '../../../../shared/enums/payment_reminder/notification_mode.dart';
import '../../../../shared/enums/payment_reminder/payment_direction.dart';
import '../../../../shared/enums/payment_reminder/reminder_frequerncy.dart';
import '../../../../shared/enums/payment_reminder/reminder_status.dart';

class PaymentReminderModel {
  final String id;
  final String title;
  final String? personName;

  // Amount is stored in paise.
  final int amountMinor;
  final String currencyCode;

  final PaymentDirection direction;
  final ReminderFrequency frequency;
  final int intervalCount;

  final DateTime startDate;
  final DateTime? endDate;
  final int? totalInstallments;

  final int reminderHour;
  final int reminderMinute;

  final NotificationMode notificationMode;
  final String message;
  final bool notificationEnabled;

  final ReminderStatus status;
  final String timezoneId;

  final DateTime createdAt;
  final DateTime updatedAt;

  const PaymentReminderModel({
    required this.id,
    required this.title,
    this.personName,
    required this.amountMinor,
    this.currencyCode = 'INR',
    required this.direction,
    required this.frequency,
    this.intervalCount = 1,
    required this.startDate,
    this.endDate,
    this.totalInstallments,
    this.reminderHour = 9,
    this.reminderMinute = 0,
    this.notificationMode = NotificationMode.notification,
    this.message = '',
    this.notificationEnabled = true,
    this.status = ReminderStatus.active,
    this.timezoneId = 'Asia/Kolkata',
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'person_name': personName,
      'amount_minor': amountMinor,
      'currency_code': currencyCode,
      'direction': direction.name,
      'frequency': frequency.name,
      'interval_count': intervalCount,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'total_installments': totalInstallments,
      'reminder_hour': reminderHour,
      'reminder_minute': reminderMinute,
      'notification_mode': notificationMode.name,
      'message': message,
      'notification_enabled': notificationEnabled ? 1 : 0,
      'status': status.name,
      'timezone_id': timezoneId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory PaymentReminderModel.fromMap(
      Map<String, Object?> map,
      ) {
    return PaymentReminderModel(
      id: map['id'] as String,
      title: map['title'] as String,
      personName: map['person_name'] as String?,
      amountMinor: map['amount_minor'] as int,
      currencyCode: map['currency_code'] as String,
      direction: PaymentDirection.values.byName(
        map['direction'] as String,
      ),
      frequency: ReminderFrequency.values.byName(
        map['frequency'] as String,
      ),
      intervalCount: map['interval_count'] as int,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: map['end_date'] == null
          ? null
          : DateTime.parse(map['end_date'] as String),
      totalInstallments: map['total_installments'] as int?,
      reminderHour: map['reminder_hour'] as int,
      reminderMinute: map['reminder_minute'] as int,
      notificationMode: NotificationMode.values.byName(
        map['notification_mode'] as String,
      ),
      message: map['message'] as String,
      notificationEnabled:
      (map['notification_enabled'] as int) == 1,
      status: ReminderStatus.values.byName(
        map['status'] as String,
      ),
      timezoneId: map['timezone_id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
