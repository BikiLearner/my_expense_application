import 'dart:math' as math;

import 'package:expence_app/core/services/notification_service.dart';
import 'package:expence_app/features/payment_reminder/data/datasource/payment_reminder_datasource.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_occurrence_model.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_reminder_model.dart';
import 'package:expence_app/shared/enums/payment_reminder/notification_mode.dart';
import 'package:expence_app/shared/enums/payment_reminder/ocurrance_status.dart';
import 'package:expence_app/shared/enums/payment_reminder/reminder_status.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../features/payment_reminder/data/repository/payment_reminder_helpers.dart';
class PaymentReminderScheduler {
  PaymentReminderScheduler({required PaymentReminderDatasource datasource})
      : _db = datasource;

  final PaymentReminderDatasource _db;

  static const _horizonDays = 120; // how far ahead occurrences are generated
  static const _maxGenerated = 400; // safety cap per reminder
  static const _baseId = 700000; // notification ids: base .. base + max
  static const _maxScheduled = 50; // OS limits pending alarms

  // ── Occurrences ────────────────────────────────────────────────────
  DateTime _addMonths(DateTime s, int months, PaymentReminderModel r) {
    final total = s.year * 12 + (s.month - 1) + months;
    final y = total ~/ 12;
    final m = total % 12 + 1;
    final lastDay = DateTime(y, m + 1, 0).day; // 31st -> 28th/30th when needed
    return DateTime(y, m, math.min(s.day, lastDay), r.reminderHour, r.reminderMinute);
  }

  /// n-th due date, always computed from the start date so months never drift
  DateTime _nth(PaymentReminderModel r, int n) {
    final s = r.startDate;
    final step = n * math.max(1, r.intervalCount);
    switch (r.frequency.name.toLowerCase()) {
      case 'daily':
        return DateTime(s.year, s.month, s.day + step.toInt(), r.reminderHour, r.reminderMinute);
      case 'weekly':
        return DateTime(s.year, s.month, s.day + 7 * step.toInt(), r.reminderHour, r.reminderMinute);
      case 'monthly':
        return _addMonths(s, step.toInt(), r);
      case 'yearly':
        return _addMonths(s, 12 * step.toInt()
            , r);
      default:
        return DateTime(s.year, s.month, s.day, r.reminderHour, r.reminderMinute);
    }
  }

  List<DateTime> dueDatesFor(PaymentReminderModel r) {
    final horizon = DateTime.now().add(const Duration(days: _horizonDays));
    final cap = math.min(r.totalInstallments ?? _maxGenerated, _maxGenerated);
    final end = r.endDate == null
        ? null
        : DateTime(r.endDate!.year, r.endDate!.month, r.endDate!.day, 23, 59);
    final dates = <DateTime>[];

    for (var n = 0; n < cap; n++) {
      final due = _nth(r, n);
      if (dates.isNotEmpty && due == dates.last) break; // unknown frequency guard
      if (end != null && due.isAfter(end)) break;
      if (!r.frequency.isOneTime && due.isAfter(horizon)) break;
      dates.add(due);
      if (r.frequency.isOneTime) break;
    }
    return dates;
  }

  Future<void> syncOccurrencesFor(PaymentReminderModel r) async {
    if (r.status == ReminderStatus.paused) return; // keep the schedule as is
    final now = DateTime.now();
    final fmt = DateFormat('yyyyMMddHHmm');

    // Not active (completed, ended...) means no future occurrences
    final expected = r.status == ReminderStatus.active
        ? [
      for (final due in dueDatesFor(r))
        PaymentOccurrenceModel(
          id: '${r.id}_${fmt.format(due)}', // same date -> same id
          reminderId: r.id,
          dueAt: due,
          amountMinor: r.amountMinor,
          status: OccurrenceStatus.upcoming,
          createdAt: now,
        ),
    ]
        : <PaymentOccurrenceModel>[];

    await _db.reconcileOccurrences(reminderId: r.id, expected: expected, now: now);
  }

  /// Run on app start: extends the rolling window of every active reminder
  Future<void> topUpAll() async {
    for (final r in await _db.getAllReminders()) {
      if (r.status == ReminderStatus.active) await syncOccurrencesFor(r);
    }
  }

  // ── Notifications ──────────────────────────────────────────────────
  bool _running = false;
  bool _again = false;

  /// Cancels and re-creates the nearest notifications. Safe to call often
  Future<void> rescheduleNotifications() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _rescheduleOnce();
      } while (_again);
    } catch (e) {
      debugPrint('Reminder rescheduling failed: $e');
    } finally {
      _running = false;
    }
  }

  Future<void> cancelAllNotifications() async {
    await Future.wait([
      for (var i = 0; i < _maxScheduled; i++)
        NotificationService.cancelPaymentReminder(_baseId + i),
    ]);
  }

  Future<void> _rescheduleOnce() async {
    await cancelAllNotifications();

    final reminders = {for (final r in await _db.getAllReminders()) r.id: r};
    final upcoming = await _db.getSchedulableOccurrences(limit: _maxScheduled);
    final saved = <String, int>{};
    var slot = 0;

    for (final o in upcoming) {
      final r = reminders[o.reminderId];
      if (r == null) continue;
      final id = _baseId + slot;
      try {
        await NotificationService.schedulePaymentReminder(
          id: id,
          title: r.title,
          body: _body(r, o),
          dueAt: o.dueAt,
          timezoneId: r.timezoneId,
          payload: 'occurrence:${o.id}',
          isAlarm: r.notificationMode == NotificationMode.alarm,
        );
        saved[o.id] = id;
        slot++;
      } catch (e) {
        debugPrint('Could not schedule ${o.id}: $e');
      }
    }
    await _db.saveNotificationIds(saved);
  }

  String _body(PaymentReminderModel r, PaymentOccurrenceModel o) {
    if (r.message.trim().isNotEmpty) return r.message.trim();
    final amount = formatMinor(o.remainingMinor);
    final who = (r.personName ?? '').trim();
    return r.direction.isOutgoing
        ? 'Pay $amount${who.isEmpty ? '' : ' to $who'}'
        : 'Collect $amount${who.isEmpty ? '' : ' from $who'}';
  }
}