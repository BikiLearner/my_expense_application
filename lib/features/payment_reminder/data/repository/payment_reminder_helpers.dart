import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expence_app/core/constants/date_constant.dart';
import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_occurrence_model.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_reminder_model.dart';
import 'package:expence_app/shared/enums/payment_reminder/ocurrance_status.dart';
import 'package:expence_app/shared/enums/payment_reminder/payment_direction.dart';
import 'package:expence_app/shared/enums/payment_reminder/reminder_frequerncy.dart';
import 'package:expence_app/shared/enums/payment_reminder/reminder_status.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Random id generated on the device, same format as Firestore ids
String newEntityId() => FirebaseFirestore.instance.collection('_ids').doc().id;

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

// ── Money (paise) ────────────────────────────────────────────────────
String _indianGroup(int n) {
  final s = n.toString();
  if (s.length <= 3) return s;
  var rest = s.substring(0, s.length - 3);
  final last3 = s.substring(s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

String formatMinor(int minor, {String symbol = '₹'}) {
  final abs = minor.abs();
  final paise = abs % 100;
  return '${minor < 0 ? '-' : ''}$symbol${_indianGroup(abs ~/ 100)}'
      '${paise == 0 ? '' : '.${paise.toString().padLeft(2, '0')}'}';
}

int? parseMinor(String text) {
  final v = double.tryParse(text.replaceAll(',', '').trim());
  if (v == null || v <= 0) return null;
  return (v * 100).round();
}

String minorToInput(int minor) =>
    (minor / 100).toStringAsFixed(minor % 100 == 0 ? 0 : 2);

String formatDue(DateTime d) =>
    '${DateConstants.ddMMMyyyy(d)}, ${DateFormat('h:mm a').format(d)}';

String scheduleLabel(ReminderFrequency f, int interval) {
  if (f.isOneTime) return 'One time';
  if (interval <= 1) return f.label;
  final unit = switch (f.name) {
    'daily' => 'days',
    'weekly' => 'weeks',
    'monthly' => 'months',
    'yearly' => 'years',
    _ => 'times',
  };
  return 'Every $interval $unit';
}

// ── Enum helpers ─────────────────────────────────────────────────────
extension PaymentDirectionX on PaymentDirection {
  bool get isOutgoing => const {'pay', 'payable', 'outgoing'}.contains(name);
  String get label => isOutgoing ? 'I pay' : 'I receive';
  String get actionLabel => isOutgoing ? 'Pay' : 'Receive';
  Color get color => isOutgoing ? AppColor.creditDue : AppColor.creditPaid;
  IconData get icon =>
      isOutgoing ? Icons.north_east_rounded : Icons.south_west_rounded;
}

extension ReminderFrequencyX on ReminderFrequency {
  bool get isOneTime => const {'once', 'oneTime', 'one_time'}.contains(name);
  String get label => switch (name) {
    'once' || 'oneTime' || 'one_time' => 'One time',
    'daily' => 'Daily',
    'weekly' => 'Weekly',
    'monthly' => 'Monthly',
    'yearly' => 'Yearly',
    _ => capitalize(name),
  };
}

extension PaymentOccurrenceX on PaymentOccurrenceModel {
  bool get isSettled =>
      status == OccurrenceStatus.paid || status == OccurrenceStatus.cancelled;

  /// Calendar days from today (negative = past), unaffected by time of day
  int daysFromToday([DateTime? now]) {
    final n = now ?? DateTime.now();
    return DateTime.utc(dueAt.year, dueAt.month, dueAt.day)
        .difference(DateTime.utc(n.year, n.month, n.day))
        .inDays;
  }

  bool isOverdue([DateTime? now]) => !isSettled && daysFromToday(now) < 0;

  double get progress => amountMinor == 0 ? 0 : (paidMinor / amountMinor).clamp(0.0, 1.0);

  (String, Color) badge([DateTime? now]) {
    if (status == OccurrenceStatus.paid) return ('Paid', AppColor.creditPaid);
    if (status == OccurrenceStatus.cancelled) return ('Cancelled', AppColor.textGrey);
    final d = daysFromToday(now);
    if (d < 0) return ('${-d}d overdue', Colors.redAccent);
    if (d == 0) return ('Today', AppColor.creditEMI);
    if (status == OccurrenceStatus.partiallyPaid) return ('Partial', AppColor.creditEMI);
    if (d == 1) return ('Tomorrow', AppColor.creditAccent);
    return ('In ${d}d', AppColor.textGrey);
  }
}

extension PaymentReminderCopy on PaymentReminderModel {
  PaymentReminderModel withStatus(ReminderStatus s) => PaymentReminderModel(
    id: id,
    title: title,
    personName: personName,
    amountMinor: amountMinor,
    currencyCode: currencyCode,
    direction: direction,
    frequency: frequency,
    intervalCount: intervalCount,
    startDate: startDate,
    endDate: endDate,
    totalInstallments: totalInstallments,
    reminderHour: reminderHour,
    reminderMinute: reminderMinute,
    notificationMode: notificationMode,
    message: message,
    notificationEnabled: notificationEnabled,
    status: s,
    timezoneId: timezoneId,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
  );
}

// ── Shared widgets ───────────────────────────────────────────────────
class ReminderChip extends StatelessWidget {
  const ReminderChip(this.label, this.color, {super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(.35)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

InputDecoration reminderInputDecoration(
    String label, {
      IconData? icon,
      String? prefix,
      String? hint,
    }) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: w),
  );

  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: TextStyle(color: AppColor.creditAccent.withOpacity(.6), fontSize: 13),
    hintStyle: TextStyle(color: AppColor.textGrey.withOpacity(.6)),
    prefixIcon: icon == null ? null : Icon(icon, color: AppColor.creditAccent, size: 18),
    prefixText: prefix,
    prefixStyle: TextStyle(color: AppColor.creditAccent.withOpacity(.7)),
    filled: true,
    fillColor: AppColor.cardBg,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border(AppColor.cardBorder),
    enabledBorder: border(AppColor.cardBorder),
    focusedBorder: border(AppColor.creditAccent, 2),
    errorBorder: border(Colors.redAccent),
    focusedErrorBorder: border(Colors.redAccent, 2),
  );
}