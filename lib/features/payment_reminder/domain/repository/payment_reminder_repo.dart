
import '../../data/model/payment_occurrence_model.dart';
import '../../data/model/payment_reminder_model.dart';
import '../../data/model/payment_transction_model.dart';

abstract class PaymentReminderRepository {
  // Reminders
  Future<void> createReminder(PaymentReminderModel reminder);

  Future<void> updateReminder(PaymentReminderModel reminder);

  Future<PaymentReminderModel?> getReminder(String reminderId);

  Future<List<PaymentReminderModel>> getAllReminders();

  // Occurrences
  Future<void> createOccurrence(PaymentOccurrenceModel occurrence);

  Future<List<PaymentOccurrenceModel>> getOccurrences(
      String reminderId,
      );

  Future<List<PaymentOccurrenceModel>> getUpcomingOccurrences({int withinDays = 60});
  // Payments
  Future<void> recordPayment({
    required PaymentTransactionModel payment,
  });

  Future<List<PaymentTransactionModel>> getPaymentHistory(
      String reminderId,
      );

  // Synchronization
  Future<void> syncPendingChanges();

  Future<void> prepare(); // restore, top up occurrences, reschedule notifications

}
