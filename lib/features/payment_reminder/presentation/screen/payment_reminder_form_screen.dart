import 'package:expence_app/core/constants/date_constant.dart';
import 'package:expence_app/core/services/notification_service.dart';
import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_reminder_model.dart';
import 'package:expence_app/features/payment_reminder/presentation/provider/payment_reminder_provider.dart';
import 'package:expence_app/shared/enums/payment_reminder/notification_mode.dart';
import 'package:expence_app/shared/enums/payment_reminder/payment_direction.dart';
import 'package:expence_app/shared/enums/payment_reminder/reminder_frequerncy.dart';
import 'package:expence_app/shared/enums/payment_reminder/reminder_status.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/repository/payment_reminder_helpers.dart';

class PaymentReminderFormScreen extends StatefulWidget {
  const PaymentReminderFormScreen({super.key, this.existing});

  final PaymentReminderModel? existing;

  @override
  State<PaymentReminderFormScreen> createState() => _PaymentReminderFormScreenState();
}

class _PaymentReminderFormScreenState extends State<PaymentReminderFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _person;
  late final TextEditingController _amount;
  late final TextEditingController _interval;
  late final TextEditingController _installments;
  late final TextEditingController _message;

  late PaymentDirection _direction;
  late ReminderFrequency _frequency;
  late DateTime _start;
  DateTime? _end;
  late TimeOfDay _time;
  late bool _notify;
  late NotificationMode _mode;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final today = DateTime.now();

    _title = TextEditingController(text: e?.title ?? '');
    _person = TextEditingController(text: e?.personName ?? '');
    _amount = TextEditingController(text: e == null ? '' : minorToInput(e.amountMinor));
    _interval = TextEditingController(text: '${e?.intervalCount ?? 1}');
    _installments = TextEditingController(text: e?.totalInstallments?.toString() ?? '');
    _message = TextEditingController(text: e?.message ?? '');

    _direction = e?.direction ?? PaymentDirection.values.first;
    _frequency = e?.frequency ??
        ReminderFrequency.values.firstWhere(
              (f) => f.name == 'monthly',
          orElse: () => ReminderFrequency.values.first,
        );
    _start = e?.startDate ?? DateTime(today.year, today.month, today.day);
    _end = e?.endDate;
    _time = TimeOfDay(hour: e?.reminderHour ?? 9, minute: e?.reminderMinute ?? 0);
    _notify = e?.notificationEnabled ?? true;
    _mode = e?.notificationMode ?? NotificationMode.notification;
  }

  @override
  void dispose() {
    for (final c in [_title, _person, _amount, _interval, _installments, _message]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final floor = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 60));
    final d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: _start.isBefore(floor) ? _start : floor,
      lastDate: DateTime(now.year + 10),
    );
    if (d == null) return;
    setState(() {
      _start = d;
      if (_end != null && _end!.isBefore(d)) _end = null;
    });
  }

  Future<void> _pickEnd() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _end ?? _start,
      firstDate: _start,
      lastDate: DateTime(_start.year + 30),
    );
    if (d != null) setState(() => _end = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final e = widget.existing;
    final now = DateTime.now();
    final oneTime = _frequency.isOneTime;

    final reminder = PaymentReminderModel(
      id: e?.id ?? newEntityId(),
      title: _title.text.trim(),
      personName: _person.text.trim().isEmpty ? null : _person.text.trim(),
      amountMinor: parseMinor(_amount.text)!,
      currencyCode: e?.currencyCode ?? 'INR',
      direction: _direction,
      frequency: _frequency,
      intervalCount: oneTime ? 1 : int.parse(_interval.text.trim()),
      startDate: DateTime(_start.year, _start.month, _start.day),
      endDate: oneTime ? null : _end,
      totalInstallments: oneTime || _installments.text.trim().isEmpty
          ? null
          : int.parse(_installments.text.trim()),
      reminderHour: _time.hour,
      reminderMinute: _time.minute,
      notificationMode: _mode,
      message: _message.text.trim(),
      notificationEnabled: _notify,
      status: e?.status ?? ReminderStatus.active,
      timezoneId: e?.timezoneId ?? 'Asia/Kolkata',
      createdAt: e?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _saving = true);
    final provider = context.read<PaymentReminderProvider>();

    try {
      if (_notify) {
        await NotificationService.requestPermission();
        if (_mode == NotificationMode.alarm) {
          await NotificationService.requestExactAlarmPermission();
        }
      }
      _isEdit ? await provider.updateReminder(reminder) : await provider.createReminder(reminder);
      if (mounted) context.pop();
    } catch (err) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the reminder. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final oneTime = _frequency.isOneTime;
    const fieldStyle = TextStyle(color: Colors.white, fontSize: 15);

    return Scaffold(
      backgroundColor: AppColor.creditSurface,
      appBar: AppBar(
        backgroundColor: AppColor.creditSurface,
        elevation: 0,
        foregroundColor: AppColor.creditAccent,
        title: Text(
          _isEdit ? 'Edit reminder' : 'New reminder',
          style: const TextStyle(color: AppColor.creditAccent, fontWeight: FontWeight.w600),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.creditAccent,
                foregroundColor: AppColor.creditDark,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColor.creditDark),
              )
                  : Text(
                _isEdit ? 'Save changes' : 'Create reminder',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Section(
              title: 'Type',
              child: Wrap(
                spacing: 10,
                children: [
                  for (final d in PaymentDirection.values)
                    ChoiceChip(
                      label: Text(d.label),
                      avatar: Icon(d.icon, size: 16, color: d.color),
                      selected: _direction == d,
                      selectedColor: d.color.withOpacity(.25),
                      backgroundColor: AppColor.cardBg,
                      labelStyle: TextStyle(
                        color: _direction == d ? d.color : AppColor.textGrey,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide(color: _direction == d ? d.color : AppColor.cardBorder),
                      onSelected: (_) => setState(() => _direction = d),
                    ),
                ],
              ),
            ),
            _Section(
              title: 'Details',
              child: Column(
                children: [
                  TextFormField(
                    controller: _title,
                    style: fieldStyle,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: reminderInputDecoration('Title', icon: Icons.title_rounded,
                        hint: 'Rent, Car EMI, Loan to Ravi...'),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _person,
                    style: fieldStyle,
                    textCapitalization: TextCapitalization.words,
                    decoration:
                    reminderInputDecoration('Person (optional)', icon: Icons.person_outline_rounded),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _amount,
                    style: fieldStyle,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: reminderInputDecoration('Amount', prefix: '₹ ',
                        icon: Icons.currency_rupee_rounded),
                    validator: (v) => parseMinor(v ?? '') == null ? 'Enter a valid amount' : null,
                  ),
                ],
              ),
            ),
            _Section(
              title: 'Schedule',
              child: Column(
                children: [
                  DropdownButtonFormField<ReminderFrequency>(
                    value: _frequency,
                    dropdownColor: AppColor.creditSurface,
                    style: fieldStyle,
                    decoration: reminderInputDecoration('Repeats', icon: Icons.repeat_rounded),
                    items: [
                      for (final f in ReminderFrequency.values)
                        DropdownMenuItem(value: f, child: Text(f.label)),
                    ],
                    onChanged: (f) => setState(() => _frequency = f ?? _frequency),
                  ),
                  if (!oneTime) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _interval,
                      style: fieldStyle,
                      keyboardType: TextInputType.number,
                      decoration: reminderInputDecoration('Repeat every (1 = each)',
                          icon: Icons.numbers_rounded),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        return (n == null || n < 1) ? 'Enter 1 or more' : null;
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  _PickerTile(
                    icon: Icons.event_rounded,
                    label: oneTime ? 'Due date' : 'Starts on',
                    value: DateConstants.ddMMMyyyy(_start),
                    onTap: _pickStart,
                  ),
                  const SizedBox(height: 12),
                  _PickerTile(
                    icon: Icons.schedule_rounded,
                    label: 'Reminder time',
                    value: _time.format(context),
                    onTap: _pickTime,
                  ),
                  if (!oneTime) ...[
                    const SizedBox(height: 12),
                    _PickerTile(
                      icon: Icons.event_busy_rounded,
                      label: 'Ends on (optional)',
                      value: _end == null ? 'Never' : DateConstants.ddMMMyyyy(_end!),
                      onTap: _pickEnd,
                      onClear: _end == null ? null : () => setState(() => _end = null),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _installments,
                      style: fieldStyle,
                      keyboardType: TextInputType.number,
                      decoration: reminderInputDecoration('Total installments (optional)',
                          icon: Icons.format_list_numbered_rounded, hint: 'e.g. 24 for a 24-month EMI'),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return null;
                        final n = int.tryParse(t);
                        return (n == null || n < 1) ? 'Enter 1 or more' : null;
                      },
                    ),
                  ],
                  if (_isEdit)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Changes apply to upcoming, unpaid occurrences only. Past records stay as they are.',
                        style: TextStyle(color: AppColor.textGrey, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            _Section(
              title: 'Notification',
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColor.creditAccent,
                    title: const Text('Remind me',
                        style: TextStyle(color: AppColor.textPrimary, fontSize: 15)),
                    value: _notify,
                    onChanged: (v) => setState(() => _notify = v),
                  ),
                  if (_notify) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 10,
                        children: [
                          for (final m in NotificationMode.values)
                            ChoiceChip(
                              label: Text(m.name == 'alarm' ? 'Alarm' : 'Notification'),
                              selected: _mode == m,
                              selectedColor: AppColor.creditAccent.withOpacity(.25),
                              backgroundColor: AppColor.cardBg,
                              labelStyle: TextStyle(
                                color: _mode == m ? AppColor.creditAccent : AppColor.textGrey,
                                fontWeight: FontWeight.w600,
                              ),
                              side: BorderSide(
                                  color: _mode == m ? AppColor.creditAccent : AppColor.cardBorder),
                              onSelected: (_) => setState(() => _mode = m),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _message,
                      style: fieldStyle,
                      maxLines: 2,
                      decoration: reminderInputDecoration('Message (optional)',
                          icon: Icons.chat_bubble_outline_rounded),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.cardBg.withOpacity(.5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: AppColor.creditAccent.withOpacity(.75),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColor.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColor.cardBorder),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColor.creditAccent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: AppColor.textGrey, fontSize: 11.5)),
                  const SizedBox(height: 2),
                  Text(value, style: const TextStyle(color: Colors.white, fontSize: 15)),
                ],
              ),
            ),
            if (onClear != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColor.textGrey),
                onPressed: onClear,
              ),
          ],
        ),
      ),
    );
  }
}