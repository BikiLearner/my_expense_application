
import 'dart:async';

import '../../../../core/services/payment_reminder_scheduler.dart';
import '../../domain/repository/payment_reminder_repo.dart';
import '../datasource/payment_reminder_datasource.dart';
import '../datasource/payment_reminder_sync_service.dart';
import '../model/payment_reminder_model.dart';
import '../model/payment_occurrence_model.dart';
import '../model/payment_transction_model.dart';


class PaymentReminderRepositoryImpl
    implements PaymentReminderRepository {
  PaymentReminderRepositoryImpl({
    PaymentReminderDatasource? datasource,
    PaymentReminderSyncService? syncService,
    PaymentReminderScheduler? scheduler,
  })  : _datasource = datasource ?? PaymentReminderDatasource.instance,
        _syncService = syncService ?? PaymentReminderSyncService.instance,
        _scheduler = scheduler ??
            PaymentReminderScheduler(
                datasource: datasource ?? PaymentReminderDatasource.instance);

  final PaymentReminderScheduler _scheduler;


  final PaymentReminderDatasource _datasource;
  final PaymentReminderSyncService _syncService;

  // ------------------------------------------
  // BACKGROUND SYNC
  // ------------------------------------------

  void _triggerSync() {
    // Local operation has already succeeded.
    // A failed sync stays in the SQLite queue for retry.
    unawaited(_syncInBackground());
  }

  Future<void> _syncInBackground() async {
    try {
      await _syncService.syncPendingChanges();
    } catch (e) {
      // Do not fail a successful local database operation
      // because the cloud is temporarily unavailable.
      print('Background payment reminder sync failed: $e');
    }
  }

  // ------------------------------------------
  // REMINDERS
  // ------------------------------------------

  @override
  Future<void> createReminder(PaymentReminderModel reminder) async {
    await _datasource.insertReminder(reminder);
    await _scheduler.syncOccurrencesFor(reminder);
    await _scheduler.rescheduleNotifications();
    _triggerSync();
  }


  @override
  Future<void> updateReminder(PaymentReminderModel reminder) async {
    await _datasource.updateReminder(reminder);
    await _scheduler.syncOccurrencesFor(reminder);
    await _scheduler.rescheduleNotifications();
    _triggerSync();
  }


  @override
  Future<PaymentReminderModel?> getReminder(
      String reminderId,
      ) {
    return _datasource.getReminder(reminderId);
  }

  @override
  Future<List<PaymentReminderModel>> getAllReminders() {
    return _datasource.getAllReminders();
  }

  // ------------------------------------------
  // OCCURRENCES
  // ------------------------------------------

  @override
  Future<void> createOccurrence(
      PaymentOccurrenceModel occurrence,
      ) async {
    await _datasource.insertOccurrence(occurrence);
    _triggerSync();
  }

  @override
  Future<List<PaymentOccurrenceModel>> getOccurrences(
      String reminderId,
      ) {
    return _datasource.getOccurrences(reminderId);
  }

  @override
  Future<List<PaymentOccurrenceModel>> getUpcomingOccurrences({int withinDays = 60}) =>
      _datasource.getUpcomingOccurrences(withinDays: withinDays);


  // ------------------------------------------
  // PAYMENTS
  // ------------------------------------------

  @override
  Future<void> recordPayment({required PaymentTransactionModel payment}) async {
    await _datasource.recordPayment(payment: payment);
    await _scheduler.rescheduleNotifications(); // a paid occurrence stops reminding
    _triggerSync();
  }

  @override
  Future<List<PaymentTransactionModel>> getPaymentHistory(
      String reminderId,
      ) {
    return _datasource.getPaymentHistory(reminderId);
  }

  @override
  Future<void> prepare() async {
    await _syncService.restoreIfLocalEmpty();
    await _scheduler.topUpAll();
    await _scheduler.rescheduleNotifications();
    _triggerSync();
  }

  // ------------------------------------------
  // FIREBASE SYNC
  // ------------------------------------------

  @override
  Future<void> syncPendingChanges() {
    return _syncService.syncPendingChanges();
  }
}
