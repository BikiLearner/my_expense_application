import 'package:expence_app/core/routes/app_routes.dart';
import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_occurrence_model.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_reminder_model.dart';
import 'package:expence_app/features/payment_reminder/presentation/provider/payment_reminder_provider.dart';
import 'package:expence_app/shared/enums/payment_reminder/reminder_status.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/repository/payment_reminder_helpers.dart';
import '../widget/payment_sheet.dart';

class PaymentReminderDashboardScreen extends StatelessWidget {
  const PaymentReminderDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColor.creditSurface,
        appBar: AppBar(
          backgroundColor: AppColor.creditSurface,
          elevation: 0,
          foregroundColor: AppColor.creditAccent,
          title: const Text(
            'Payment Reminders',
            style: TextStyle(color: AppColor.creditAccent, fontWeight: FontWeight.w600),
          ),
          bottom: const TabBar(
            indicatorColor: AppColor.creditAccent,
            labelColor: AppColor.creditAccent,
            unselectedLabelColor: AppColor.textGrey,
            tabs: [Tab(text: 'Upcoming'), Tab(text: 'All reminders')],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(AppRoutes.paymentReminderForm),
          backgroundColor: AppColor.creditAccent,
          foregroundColor: AppColor.creditDark,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New reminder'),
        ),
        body: Consumer<PaymentReminderProvider>(
          builder: (context, p, _) {
            if (!p.hasLoadedOnce && p.errorMessage == null) {
              return const Center(
                child: CircularProgressIndicator(color: AppColor.creditAccent),
              );
            }
            if (!p.hasLoadedOnce) {
              return _Message(
                icon: Icons.cloud_off_rounded,
                text: 'Could not load your reminders',
                actionLabel: 'Retry',
                onAction: p.refresh,
              );
            }
            return Column(
              children: [
                _SummaryHeader(
                  toPay: p.pendingToPayMinor,
                  toReceive: p.pendingToReceiveMinor,
                  overdue: p.totalOverduePayments,
                ),
                const Expanded(
                  child: TabBarView(children: [_UpcomingTab(), _RemindersTab()]),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({required this.toPay, required this.toReceive, required this.overdue});

  final int toPay;
  final int toReceive;
  final int overdue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  label: 'To pay',
                  minor: toPay,
                  color: AppColor.creditDue,
                  icon: Icons.north_east_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryTile(
                  label: 'To receive',
                  minor: toReceive,
                  color: AppColor.creditPaid,
                  icon: Icons.south_west_rounded,
                ),
              ),
            ],
          ),
          if (overdue > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent.withOpacity(.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 18, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Text(
                    '$overdue overdue ${overdue == 1 ? 'payment' : 'payments'}',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.minor,
    required this.color,
    required this.icon,
  });

  final String label;
  final int minor;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color.withOpacity(.18), color.withOpacity(.05)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: AppColor.textGrey, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMinor(minor),
              style: const TextStyle(
                color: AppColor.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Upcoming ─────────────────────────────────────────────────────────
class _UpcomingTab extends StatelessWidget {
  const _UpcomingTab();

  List<Object> _group(List<PaymentOccurrenceModel> list) {
    final now = DateTime.now();
    final overdue = <PaymentOccurrenceModel>[];
    final today = <PaymentOccurrenceModel>[];
    final week = <PaymentOccurrenceModel>[];
    final later = <PaymentOccurrenceModel>[];

    for (final o in list) {
      final d = o.daysFromToday(now);
      if (d < 0) {
        overdue.add(o);
      } else if (d == 0) {
        today.add(o);
      } else if (d <= 7) {
        week.add(o);
      } else {
        later.add(o);
      }
    }

    return <Object>[
      if (overdue.isNotEmpty) ...['Overdue', ...overdue],
      if (today.isNotEmpty) ...['Today', ...today],
      if (week.isNotEmpty) ...['Next 7 days', ...week],
      if (later.isNotEmpty) ...['Later', ...later],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PaymentReminderProvider>();
    final items = _group(p.upcomingOccurrences);

    return RefreshIndicator(
      color: AppColor.creditAccent,
      onRefresh: p.refresh,
      child: items.isEmpty
          ? ListView(
        children: const [
          SizedBox(height: 80),
          _Message(
            icon: Icons.event_available_rounded,
            text: 'Nothing due in the next 60 days',
          ),
        ],
      )
          : ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final item = items[i];

          if (item is String) {
            return Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              child: Text(
                item.toUpperCase(),
                style: TextStyle(
                  color: item == 'Overdue' ? Colors.redAccent : AppColor.textGrey,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            );
          }

          final o = item as PaymentOccurrenceModel;
          final r = p.reminderOf(o.reminderId);
          if (r == null) return const SizedBox.shrink();

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OccurrenceTile(occurrence: o, reminder: r),
          );
        },
      ),
    );
  }
}

class _OccurrenceTile extends StatelessWidget {
  const _OccurrenceTile({required this.occurrence, required this.reminder});

  final PaymentOccurrenceModel occurrence;
  final PaymentReminderModel reminder;

  @override
  Widget build(BuildContext context) {
    final color = reminder.direction.color;
    final (badgeText, badgeColor) = occurrence.badge();
    final who = (reminder.personName ?? '').trim();

    return Container(
      decoration: BoxDecoration(
        color: AppColor.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(.06)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push(AppRoutes.paymentReminderDetails, extra: reminder.id),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withOpacity(.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(reminder.direction.icon, color: color, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reminder.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColor.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${who.isEmpty ? '' : '$who • '}${formatDue(occurrence.dueAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColor.textGrey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 110),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              formatMinor(occurrence.remainingMinor),
                              style: TextStyle(
                                color: color,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        ReminderChip(badgeText, badgeColor),
                      ],
                    ),
                  ],
                ),
                if (occurrence.paidMinor > 0) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: occurrence.progress,
                      minHeight: 5,
                      backgroundColor: Colors.white.withOpacity(.08),
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${formatMinor(occurrence.paidMinor)} of ${formatMinor(occurrence.amountMinor)} done',
                      style: const TextStyle(color: AppColor.textGrey, fontSize: 11),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    height: 34,
                    child: OutlinedButton.icon(
                      onPressed: () => showPaymentSheet(
                        context,
                        occurrence: occurrence,
                        reminder: reminder,
                      ),
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: Text(reminder.direction.actionLabel),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: color,
                        side: BorderSide(color: color.withOpacity(.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── All reminders ────────────────────────────────────────────────────
class _RemindersTab extends StatelessWidget {
  const _RemindersTab();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PaymentReminderProvider>();
    final list = [...p.reminders]..sort((a, b) {
      int rank(PaymentReminderModel r) => r.status == ReminderStatus.active ? 0 : 1;
      return rank(a).compareTo(rank(b));
    });

    return RefreshIndicator(
      color: AppColor.creditAccent,
      onRefresh: p.refresh,
      child: list.isEmpty
          ? ListView(
        children: [
          const SizedBox(height: 80),
          _Message(
            icon: Icons.notifications_none_rounded,
            text: 'No reminders yet.\nAdd rent, EMIs, subscriptions or money you lent.',
            actionLabel: 'Add reminder',
            onAction: () => context.push(AppRoutes.paymentReminderForm),
          ),
        ],
      )
          : ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final r = list[i];
          final next = p.nextOccurrenceOf(r.id);
          return _ReminderTile(reminder: r, next: next);
        },
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({required this.reminder, required this.next});

  final PaymentReminderModel reminder;
  final PaymentOccurrenceModel? next;

  @override
  Widget build(BuildContext context) {
    final r = reminder;
    final color = r.direction.color;
    final active = r.status == ReminderStatus.active;
    final who = (r.personName ?? '').trim();

    return Opacity(
      opacity: active ? 1 : .6,
      child: Container(
        decoration: BoxDecoration(
          color: AppColor.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(.25)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.push(AppRoutes.paymentReminderDetails, extra: r.id),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withOpacity(.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(r.direction.icon, color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColor.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${scheduleLabel(r.frequency, r.intervalCount)}${who.isEmpty ? '' : ' • $who'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColor.textGrey, fontSize: 12),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          next == null ? 'Nothing upcoming' : 'Next: ${formatDue(next!.dueAt)}',
                          style: TextStyle(
                            color: AppColor.creditAccent.withOpacity(.7),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatMinor(r.amountMinor),
                        style: TextStyle(
                          color: color,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (!active) ...[
                        const SizedBox(height: 4),
                        ReminderChip(capitalize(r.status.name), AppColor.textGrey),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.actionLabel, this.onAction});

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColor.creditAccent.withOpacity(.4)),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColor.creditAccent.withOpacity(.6), fontSize: 15),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.creditAccent,
                  foregroundColor: AppColor.creditDark,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}