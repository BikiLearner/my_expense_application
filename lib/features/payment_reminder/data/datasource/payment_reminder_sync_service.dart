import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expence_app/features/payment_reminder/data/datasource/payment_reminder_datasource.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';

import '../model/payment_occurrence_model.dart';
import '../model/payment_reminder_model.dart';
import '../model/payment_transction_model.dart';

class PaymentReminderSyncService {
  PaymentReminderSyncService._();

  static final PaymentReminderSyncService instance =
      PaymentReminderSyncService._();

  final PaymentReminderDatasource _database = PaymentReminderDatasource.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isSyncing = false;

  Map<String, Object?> _cloudMap(Map<String, Object?> m) =>
      Map.of(m)..remove('notification_id')..remove('notification_scheduled_at');

  /// Upload all pending local changes to Firebase.
  Future<void> syncPendingChanges() async {
    if (_isSyncing) return;

    final uid = _auth.currentUser?.uid;

    // User must be logged in.
    if (uid == null) return;

    _isSyncing = true;

    try {
      while (true) {
        final pendingItems = await _database.getPendingSyncItems(limit: 50);

        if (pendingItems.isEmpty) break;

        // Process in queue order.
        for (final item in pendingItems) {
          final queueId = item['id'] as int;
          final entityType = item['entity_type'] as String;
          final entityId = item['entity_id'] as String;
          final operation = item['operation'] as String;

          if (operation != 'upsert') {
            throw UnsupportedError('Unsupported sync operation: $operation');
          }

          await _uploadEntity(uid: uid, entityType: entityType, entityId: entityId)
              .timeout(const Duration(seconds: 15)); // offline writes never complete
          await _database.removeSyncQueueItem(queueId);
        }
      }
    } catch (e) {
      // Keep the failed item in the queue for the next retry.
      debugPrint('Payment reminder sync failed: $e'); // item stays queued
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _uploadEntity({
    required String uid,
    required String entityType,
    required String entityId,
  }) async {
    final base = _firestore.collection('users').doc(uid).collection('paymentReminders');

    switch (entityType) {
      case 'reminder':
        final r = await _database.getReminder(entityId);
        if (r == null) return; // gone locally: drop the queue item
        await base.doc(r.id).set(_cloudMap(r.toMap()), SetOptions(merge: true));

      case 'occurrence':
        final o = await _database.getOccurrenceById(entityId);
        if (o == null) return;
        await base.doc(o.reminderId).collection('occurrences').doc(o.id)
            .set(_cloudMap(o.toMap()), SetOptions(merge: true));

      case 'transaction':
        final t = await _database.getTransactionById(entityId);
        if (t == null) return;
        await base.doc(t.reminderId).collection('transactions').doc(t.id)
            .set(_cloudMap(t.toMap()), SetOptions(merge: true));

      default:
        return; // unknown type from an older build: drop it
    }
  }

  Timer? _syncTimer;

  /// Start periodic synchronization.
  void startPeriodicSync({
    Duration interval = const Duration(minutes: 5),
  }) {
    _syncTimer?.cancel();

    // Sync immediately.
    syncPendingChanges();

    // Then sync every 5 minutes.
    _syncTimer = Timer.periodic(interval, (_) {
      syncPendingChanges();
    });
  }


  /// New phone or reinstall: pull everything once if the local DB is empty
  Future<void> restoreIfLocalEmpty() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || await _database.hasAnyReminder()) return;

    try {
      final base = _firestore.collection('users').doc(uid).collection('paymentReminders');
      final reminders = await base.get().timeout(const Duration(seconds: 15));

      for (final doc in reminders.docs) {
        final occurrences = await doc.reference.collection('occurrences').get();
        final transactions = await doc.reference.collection('transactions').get();

        await _database.importFromCloud(
          reminder: PaymentReminderModel.fromMap(Map<String, Object?>.from(doc.data())),
          occurrences: [
            for (final d in occurrences.docs)
              PaymentOccurrenceModel.fromMap(Map<String, Object?>.from(d.data())),
          ],
          transactions: [
            for (final d in transactions.docs)
              PaymentTransactionModel.fromMap(Map<String, Object?>.from(d.data())),
          ],
        );
      }
    } catch (e) {
      debugPrint('Payment reminder restore failed: $e');
    }
  }
  /// Stop periodic synchronization.
  void stopPeriodicSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }
}
