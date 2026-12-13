import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_occurrence_model.dart';
import 'package:expence_app/features/payment_reminder/data/model/payment_reminder_model.dart';
import 'package:expence_app/features/payment_reminder/presentation/provider/payment_reminder_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository/payment_reminder_helpers.dart';

Future<void> showPaymentSheet(
    BuildContext context, {
      required PaymentOccurrenceModel occurrence,
      required PaymentReminderModel reminder,
    }) {
  // Read now: the sheet may sit outside the provider's subtree
  final provider = context.read<PaymentReminderProvider>();
  final messenger = ScaffoldMessenger.of(context);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColor.creditSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: _PaymentSheet(
        occurrence: occurrence,
        reminder: reminder,
        provider: provider,
        messenger: messenger,
      ),
    ),
  );
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({
    required this.occurrence,
    required this.reminder,
    required this.provider,
    required this.messenger,
  });

  final PaymentOccurrenceModel occurrence;
  final PaymentReminderModel reminder;
  final PaymentReminderProvider provider;
  final ScaffoldMessengerState messenger;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  late final TextEditingController _amount =
  TextEditingController(text: minorToInput(widget.occurrence.remainingMinor));
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _submit() async {
    final remaining = widget.occurrence.remainingMinor;
    final minor = parseMinor(_amount.text);

    if (minor == null) {
      setState(() => _error = 'Enter a valid amount');
      return;
    }
    if (minor > remaining) {
      setState(() => _error = 'Only ${formatMinor(remaining)} is remaining');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.provider.payOccurrence(
        occurrence: widget.occurrence,
        amountMinor: minor,
        paymentDate: _date,
        note: _note.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.messenger.showSnackBar(
        SnackBar(content: Text('${formatMinor(minor)} recorded')),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save the payment';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reminder;
    final remaining = widget.occurrence.remainingMinor;
    final color = r.direction.color;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              r.direction.isOutgoing ? 'Record payment' : 'Record receipt',
              style: const TextStyle(
                color: AppColor.creditAccent,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${r.title} • ${formatMinor(remaining)} remaining',
              style: const TextStyle(color: AppColor.textGrey, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: reminderInputDecoration('Amount', prefix: '₹ ')
                  .copyWith(errorText: _error),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: Text('Full ${formatMinor(remaining)}'),
                  onPressed: () =>
                      setState(() => _amount.text = minorToInput(remaining)),
                ),
                if (remaining > 1)
                  ActionChip(
                    label: const Text('Half'),
                    onPressed: () => setState(
                            () => _amount.text = minorToInput((remaining / 2).round())),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: reminderInputDecoration('Date', icon: Icons.calendar_month_rounded),
                child: Text(
                  formatDue(_date).split(',').first,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              style: const TextStyle(color: Colors.white),
              decoration: reminderInputDecoration('Note (optional)', icon: Icons.notes_rounded),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _busy
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
                    : Text('Confirm', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}