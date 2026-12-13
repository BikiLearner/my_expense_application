import 'package:firebase_auth/firebase_auth.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../shared/enums/payment_reminder/ocurrance_status.dart';
import '../model/payment_occurrence_model.dart';
import '../model/payment_reminder_model.dart';
import '../model/payment_transction_model.dart';

class PaymentReminderDatasource {
  PaymentReminderDatasource._();

  static final PaymentReminderDatasource instance = PaymentReminderDatasource._();


  Future<Database>? _opening;
  String? _openUid;

  Future<Database> get database {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Future.error(StateError('User is not logged in.'));

    if (_opening == null || _openUid != uid) {
      final previous = _opening;
      _openUid = uid;
      _opening = () async {
        if (previous != null) {
          try {
            await (await previous).close();
          } catch (_) {}
        }
        final path = join(await getDatabasesPath(), 'payment_reminders_$uid.db');
        return openDatabase(
          path,
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: _createDatabase,
        );
      }();
    }
    return _opening!;
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE payment_reminders (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        person_name TEXT,
        amount_minor INTEGER NOT NULL,
        currency_code TEXT NOT NULL,
        direction TEXT NOT NULL,
        frequency TEXT NOT NULL,
        interval_count INTEGER NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT,
        total_installments INTEGER,
        reminder_hour INTEGER NOT NULL,
        reminder_minute INTEGER NOT NULL,
        notification_mode TEXT NOT NULL,
        message TEXT NOT NULL,
        notification_enabled INTEGER NOT NULL,
        status TEXT NOT NULL,
        timezone_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE payment_occurrences (
        id TEXT PRIMARY KEY,
        reminder_id TEXT NOT NULL,
        due_at TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        paid_minor INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        notification_id INTEGER,
        notification_scheduled_at TEXT,
        created_at TEXT NOT NULL,

        FOREIGN KEY(reminder_id)
          REFERENCES payment_reminders(id)
          ON DELETE RESTRICT,

        UNIQUE(reminder_id, due_at),

        CHECK(amount_minor > 0),
        CHECK(paid_minor >= 0),
        CHECK(paid_minor <= amount_minor)
      )
    ''');

    await db.execute('''
      CREATE TABLE payment_transactions (
        id TEXT PRIMARY KEY,
        reminder_id TEXT NOT NULL,
        occurrence_id TEXT,
        amount_minor INTEGER NOT NULL,
        payment_date TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,

        FOREIGN KEY(reminder_id)
          REFERENCES payment_reminders(id)
          ON DELETE RESTRICT,

        FOREIGN KEY(occurrence_id)
          REFERENCES payment_occurrences(id)
          ON DELETE RESTRICT,

        CHECK(amount_minor > 0)
      )
    ''');

    await db.execute('''
      CREATE TABLE reminder_sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_occurrence_due
      ON payment_occurrences(status, due_at)
    ''');

    await db.execute('''
      CREATE INDEX idx_occurrence_reminder
      ON payment_occurrences(reminder_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_transaction_reminder
      ON payment_transactions(reminder_id, payment_date)
    ''');

    await db.execute('''
      CREATE INDEX idx_sync_queue
      ON reminder_sync_queue(id)
    ''');
  }

  // ------------------------------------------
  // REMINDERS
  // ------------------------------------------

  Future<void> insertReminder(PaymentReminderModel reminder) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.insert(
        'payment_reminders',
        reminder.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      await _enqueueSync(txn, 'reminder', reminder.id);
    });
  }

  Future<List<PaymentReminderModel>> getAllReminders() async {
    final db = await database;

    final rows = await db.query(
      'payment_reminders',
      orderBy: 'created_at DESC',
    );

    return rows.map(PaymentReminderModel.fromMap).toList();
  }

  Future<PaymentReminderModel?> getReminder(String reminderId) async {
    final db = await database;

    final rows = await db.query(
      'payment_reminders',
      where: 'id = ?',
      whereArgs: [reminderId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return PaymentReminderModel.fromMap(rows.first);
  }

  Future<void> updateReminder(PaymentReminderModel reminder) async {
    final db = await database;

    await db.transaction((txn) async {
      final updated = await txn.update(
        'payment_reminders',
        reminder.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [reminder.id],
      );

      if (updated == 0) {
        throw StateError('Reminder not found');
      }

      await _enqueueSync(txn, 'reminder', reminder.id);
    });
  }

  // ------------------------------------------
  // OCCURRENCES
  // ------------------------------------------

  Future<void> insertOccurrence(PaymentOccurrenceModel occurrence) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.insert(
        'payment_occurrences',
        occurrence.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      await _enqueueSync(txn, 'occurrence', occurrence.id);
    });
  }

  Future<List<PaymentOccurrenceModel>> getOccurrences(String reminderId) async {
    final db = await database;

    final rows = await db.query(
      'payment_occurrences',
      where: 'reminder_id = ?',
      whereArgs: [reminderId],
      orderBy: 'due_at ASC',
    );

    return rows.map(PaymentOccurrenceModel.fromMap).toList();
  }

  Future<List<PaymentOccurrenceModel>> getUpcomingOccurrences({int withinDays = 60}) async {
    final db = await database;
    final until = DateTime.now().add(Duration(days: withinDays)).toIso8601String();

    final rows = await db.rawQuery('''
    SELECT o.* FROM payment_occurrences o
    JOIN payment_reminders r ON r.id = o.reminder_id
    WHERE r.status = 'active'
      AND o.status NOT IN ('paid', 'cancelled')
      AND o.due_at <= ?
    ORDER BY o.due_at ASC
  ''', [until]);

    return rows.map(PaymentOccurrenceModel.fromMap).toList();
  }

  // ------------------------------------------
  // PAYMENT TRANSACTIONS
  // ------------------------------------------

  Future<void> recordPayment({required PaymentTransactionModel payment}) async {
    if (payment.amountMinor <= 0) {
      throw StateError('Payment amount must be greater than zero');
    }
    final db = await database;

    await db.transaction((txn) async {
      final occurrenceId = payment.occurrenceId;

      if (occurrenceId != null) {
        final rows = await txn.query(
          'payment_occurrences',
          where: 'id = ? AND reminder_id = ?',
          whereArgs: [occurrenceId, payment.reminderId],
          limit: 1,
        );
        if (rows.isEmpty) throw StateError('Occurrence not found');

        final occurrence = PaymentOccurrenceModel.fromMap(rows.first);
        if (occurrence.status == OccurrenceStatus.cancelled) {
          throw StateError('This occurrence was cancelled');
        }
        if (payment.amountMinor > occurrence.remainingMinor) {
          throw StateError('Payment exceeds the remaining amount');
        }

        final newPaid = occurrence.paidMinor + payment.amountMinor;
        final newStatus = newPaid == occurrence.amountMinor
            ? OccurrenceStatus.paid
            : OccurrenceStatus.partiallyPaid;

        await txn.update(
          'payment_occurrences',
          {'paid_minor': newPaid, 'status': newStatus.name},
          where: 'id = ?',
          whereArgs: [occurrence.id],
        );
        await _enqueueSync(txn, 'occurrence', occurrence.id);
      }

      await txn.insert('payment_transactions', payment.toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort);
      await _enqueueSync(txn, 'transaction', payment.id);
    });
  }

  Future<List<PaymentTransactionModel>> getPaymentHistory(
    String reminderId,
  ) async {
    final db = await database;

    final rows = await db.query(
      'payment_transactions',
      where: 'reminder_id = ?',
      whereArgs: [reminderId],
      orderBy: 'payment_date DESC',
    );

    return rows.map(PaymentTransactionModel.fromMap).toList();
  }

  // ------------------------------------------
// SYNC SUPPORT
// ------------------------------------------

  Future<List<Map<String, dynamic>>> getPendingSyncItems({
    int limit = 50,
  }) async {
    final db = await database;

    return db.query(
      'reminder_sync_queue',
      orderBy: 'id ASC',
      limit: limit,
    );
  }

  Future<PaymentOccurrenceModel?> getOccurrenceById(
      String occurrenceId,
      ) async {
    final db = await database;

    final rows = await db.query(
      'payment_occurrences',
      where: 'id = ?',
      whereArgs: [occurrenceId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return PaymentOccurrenceModel.fromMap(rows.first);
  }

  Future<PaymentTransactionModel?> getTransactionById(
      String transactionId,
      ) async {
    final db = await database;

    final rows = await db.query(
      'payment_transactions',
      where: 'id = ?',
      whereArgs: [transactionId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return PaymentTransactionModel.fromMap(rows.first);
  }

  Future<void> removeSyncQueueItem(int queueId) async {
    final db = await database;

    await db.delete(
      'reminder_sync_queue',
      where: 'id = ?',
      whereArgs: [queueId],
    );
  }
  // ------------------------------------------
  // SYNC QUEUE
  // ------------------------------------------




  Future<void> _enqueueSync(Transaction txn, String entityType, String entityId) async {
    await txn.delete(
      'reminder_sync_queue',
      where: 'entity_type = ? AND entity_id = ?',
      whereArgs: [entityType, entityId],
    );
    await txn.insert('reminder_sync_queue', {
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': 'upsert',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Makes the stored occurrences match [expected]. Only future, unpaid rows
  /// are changed, so history is never rewritten.
  Future<void> reconcileOccurrences({
    required String reminderId,
    required List<PaymentOccurrenceModel> expected,
    required DateTime now,
  }) async {
    final db = await database;
    final nowKey = now.toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query('payment_occurrences',
          where: 'reminder_id = ?', whereArgs: [reminderId]);
      final existing = {
        for (final r in rows) r['due_at'] as String: PaymentOccurrenceModel.fromMap(r),
      };
      final expectedKeys = <String>{};

      for (final e in expected) {
        final key = e.dueAt.toIso8601String();
        expectedKeys.add(key);
        final old = existing[key];

        if (old == null) {
          await txn.insert('payment_occurrences', e.toMap(),
              conflictAlgorithm: ConflictAlgorithm.ignore);
          await _enqueueSync(txn, 'occurrence', e.id);
          continue;
        }

        final isFuture = key.compareTo(nowKey) > 0;
        final needsUpdate = isFuture &&
            old.paidMinor == 0 &&
            (old.amountMinor != e.amountMinor ||
                old.status == OccurrenceStatus.cancelled);
        if (needsUpdate) {
          await txn.update(
            'payment_occurrences',
            {'amount_minor': e.amountMinor, 'status': OccurrenceStatus.upcoming.name},
            where: 'id = ?',
            whereArgs: [old.id],
          );
          await _enqueueSync(txn, 'occurrence', old.id);
        }
      }

      for (final entry in existing.entries) {
        final o = entry.value;
        final isFuture = entry.key.compareTo(nowKey) > 0;
        if (!expectedKeys.contains(entry.key) &&
            isFuture &&
            o.paidMinor == 0 &&
            o.status != OccurrenceStatus.cancelled) {
          await txn.update(
            'payment_occurrences',
            {'status': OccurrenceStatus.cancelled.name},
            where: 'id = ?',
            whereArgs: [o.id],
          );
          await _enqueueSync(txn, 'occurrence', o.id);
        }
      }
    });
  }

  /// Nearest unpaid occurrences of active reminders that want notifications
  Future<List<PaymentOccurrenceModel>> getSchedulableOccurrences({required int limit}) async {
    final db = await database;
    final rows = await db.rawQuery('''
    SELECT o.* FROM payment_occurrences o
    JOIN payment_reminders r ON r.id = o.reminder_id
    WHERE r.status = 'active' AND r.notification_enabled = 1
      AND o.status NOT IN ('paid', 'cancelled') AND o.due_at > ?
    ORDER BY o.due_at ASC LIMIT ?
  ''', [DateTime.now().toIso8601String(), limit]);
    return rows.map(PaymentOccurrenceModel.fromMap).toList();
  }

  /// Device-only bookkeeping, deliberately not queued for sync
  Future<void> saveNotificationIds(Map<String, int> idsByOccurrence) async {
    final db = await database;
    final stamp = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update('payment_occurrences',
          {'notification_id': null, 'notification_scheduled_at': null},
          where: 'notification_id IS NOT NULL');
      for (final e in idsByOccurrence.entries) {
        await txn.update('payment_occurrences',
            {'notification_id': e.value, 'notification_scheduled_at': stamp},
            where: 'id = ?', whereArgs: [e.key]);
      }
    });
  }

  Future<bool> hasAnyReminder() async {
    final db = await database;
    final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM payment_reminders'));
    return (count ?? 0) > 0;
  }

  /// Used when restoring from the cloud: no sync queue entries
  Future<void> importFromCloud({
    required PaymentReminderModel reminder,
    required List<PaymentOccurrenceModel> occurrences,
    required List<PaymentTransactionModel> transactions,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('payment_reminders', reminder.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
      for (final o in occurrences) {
        await txn.insert('payment_occurrences', o.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      for (final t in transactions) {
        await txn.insert('payment_transactions', t.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }
}
