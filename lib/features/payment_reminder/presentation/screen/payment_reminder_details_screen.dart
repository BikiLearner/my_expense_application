import 'package:expence_app/core/constants/date_constant.dart';
import 'package:expence_app/core/routes/app_routes.dart';
import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_occurrence_model.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_reminder_model.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_transction_model.dart';
import 'package:expence_app/features/payment_reminder/presentation/provider/payment_reminder_provider.dart';
import 'package:expence_app/shared/enums/payment_reminder/reminder_status.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/repository/payment_reminder_helpers.dart';
import '../widget/payment_sheet.dart';

class PaymentReminderDetailsScreen extends StatefulWidget {
  const PaymentReminderDetailsScreen({super.key, required this.reminderId});

  final String reminderId;

  @override
  State<PaymentReminderDetailsScreen> createState() => _PaymentReminderDetailsScreenState();
}

class _PaymentReminderDetailsScreenState extends State<PaymentReminderDetailsScreen> {
  late final PaymentReminderProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<PaymentReminderProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _provider.loadReminderDetails(widget.reminderId).catchError((_) {});
    });
  }

  @override
  void dispose() {
    // Notifying while the tree is being torn down throws, so defer it
    WidgetsBinding.instance.addPostFrameCallback((_) => _provider.clearSelectedReminder());
    super.dispose();
  }

  Future<void> _confirmEnd(PaymentReminderModel r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColor.creditSurface,
        title: const Text('End this reminder?', style: TextStyle(color: AppColor.textPrimary)),
        content: const Text(
          'Upcoming unpaid occurrences will be cancelled. Your payment history is kept.',
          style: TextStyle(color: AppColor.textGrey),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('End', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _provider.setReminderStatus(r, ReminderStatus.completed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PaymentReminderProvider>(
      builder: (context, p, _) {
        final r = p.selectedReminder;

        if (r == null || r.id != widget.reminderId) {
          return Scaffold(
            backgroundColor: AppColor.creditSurface,
            appBar: AppBar(
              backgroundColor: AppColor.creditSurface,
              elevation: 0,
              foregroundColor: AppColor.creditAccent,
            ),
            body: Center(
              child: p.isDetailsLoading || p.errorMessage == null
                  ? const CircularProgressIndicator(color: AppColor.creditAccent)
                  : Text(p.errorMessage!, style: const TextStyle(color: AppColor.textGrey)),
            ),
          );
        }

        final unsettled = p.selectedOccurrences.where((o) => !o.isSettled).take(12).toList();
        final canEdit = r.status == ReminderStatus.active || r.status == ReminderStatus.paused;

        return Scaffold(
          backgroundColor: AppColor.creditSurface,
          appBar: AppBar(
            backgroundColor: AppColor.creditSurface,
            elevation: 0,
            foregroundColor: AppColor.creditAccent,
            title: Text(
              r.title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColor.creditAccent, fontWeight: FontWeight.w600),
            ),
            actions: [
              if (canEdit)
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push(AppRoutes.paymentReminderForm, extra: r),
                ),
            ],
          ),
          body: RefreshIndicator(
            color: AppColor.creditAccent,
            onRefresh: () => p.loadReminderDetails(r.id),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _HeaderCard(reminder: r),
                if (canEdit) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => p.setReminderStatus(
                            r,
                            r.status == ReminderStatus.active
                                ? ReminderStatus.paused
                                : ReminderStatus.active,
                          ),
                          icon: Icon(
                            r.status == ReminderStatus.active
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 18,
                          ),
                          label: Text(r.status == ReminderStatus.active ? 'Pause' : 'Resume'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColor.creditAccent,
                            side: BorderSide(color: AppColor.creditAccent.withOpacity(.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _confirmEnd(r),
                          icon: const Icon(Icons.stop_circle_outlined, size: 18),
                          label: const Text('End'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: BorderSide(color: Colors.redAccent.withOpacity(.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                _SectionTitle('Upcoming'),
                if (unsettled.isEmpty)
                  const _EmptyLine('No pending occurrences')
                else
                  for (final o in unsettled) _OccurrenceRow(occurrence: o, reminder: r),
                _SectionTitle('Payment history'),
                if (p.paymentHistory.isEmpty)
                  const _EmptyLine('No payments recorded yet')
                else
                  for (final t in p.paymentHistory) _TransactionRow(tx: t, color: r.direction.color),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.reminder});

  final PaymentReminderModel reminder;

  @override
  Widget build(BuildContext context) {
    final r = reminder;
    final color = r.direction.color;
    final who = (r.personName ?? '').trim();
    final ends = r.endDate != null
        ? DateConstants.ddMMMyyyy(r.endDate!)
        : r.totalInstallments != null
        ? '${r.totalInstallments} installments'
        : 'No end';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(.22), AppColor.cardBg],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withOpacity(.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ReminderChip(r.direction.label, color),
              const Spacer(),
              ReminderChip(
                capitalize(r.status.name),
                r.status == ReminderStatus.active ? AppColor.creditPaid : AppColor.textGrey,
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMinor(r.amountMinor),
              style: const TextStyle(
                color: AppColor.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            scheduleLabel(r.frequency, r.intervalCount),
            style: const TextStyle(color: AppColor.textGrey, fontSize: 13),
          ),
          if (who.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person_outline_rounded, size: 16, color: AppColor.textGrey),
                const SizedBox(width: 6),
                Text(who, style: const TextStyle(color: AppColor.textPrimary, fontSize: 13)),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Divider(color: Colors.white.withOpacity(.08), height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              _Fact('Starts', DateConstants.ddMMMyyyy(r.startDate)),
              _Fact('Ends', ends),
              _Fact(
                'Reminder',
                TimeOfDay(hour: r.reminderHour, minute: r.reminderMinute).format(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColor.textGrey, fontSize: 11)),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColor.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: AppColor.creditAccent.withOpacity(.75),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: const TextStyle(color: AppColor.textGrey, fontSize: 13)),
  );
}

class _OccurrenceRow extends StatelessWidget {
  const _OccurrenceRow({required this.occurrence, required this.reminder});

  final PaymentOccurrenceModel occurrence;
  final PaymentReminderModel reminder;

  @override
  Widget build(BuildContext context) {
    final (badgeText, badgeColor) = occurrence.badge();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(.06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDue(occurrence.dueAt),
                  style: const TextStyle(
                    color: AppColor.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    ReminderChip(badgeText, badgeColor),
                    if (occurrence.paidMinor > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${formatMinor(occurrence.paidMinor)} done',
                        style: const TextStyle(color: AppColor.textGrey, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Text(
            formatMinor(occurrence.remainingMinor),
            style: TextStyle(
              color: reminder.direction.color,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: reminder.direction.actionLabel,
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.check_circle_outline_rounded, color: reminder.direction.color),
            onPressed: () => showPaymentSheet(context, occurrence: occurrence, reminder: reminder),
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.tx, required this.color});

  final PaymentTransactionModel tx;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.cardBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.receipt_long_rounded, size: 18, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateConstants.ddMMMyyyy(tx.paymentDate),
                  style: const TextStyle(color: AppColor.textPrimary, fontSize: 14),
                ),
                if ((tx.note ?? '').isNotEmpty)
                  Text(
                    tx.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColor.textGrey, fontSize: 12),
                  ),
              ],
            ),
          ),
          Text(
            formatMinor(tx.amountMinor),
            style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}