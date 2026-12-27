import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_color.dart';
import '../../data/models/income_model.dart';
import '../providers/income_provider.dart';

/// Add / edit form, shown as a bottom sheet.
class IncomeFormDialog extends StatefulWidget {
  const IncomeFormDialog({super.key, required this.provider, this.income});

  final IncomeProvider provider;
  final IncomeModel? income;

  static Future<void> show(BuildContext context, {IncomeModel? income}) {
    final provider = context.read<IncomeProvider>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColor.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => IncomeFormDialog(provider: provider, income: income),
    );
  }

  @override
  State<IncomeFormDialog> createState() => _IncomeFormDialogState();
}

class _IncomeFormDialogState extends State<IncomeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _earnedDate = widget.income?.earnedDate ?? DateTime.now();
  late final _source = TextEditingController(text: widget.income?.source);
  late final _description = TextEditingController(
    text: widget.income?.description,
  );
  late final _amount = TextEditingController(
    text: widget.income?.amount.toStringAsFixed(2),
  );

  bool _isSubmitting = false;

  bool get _isEditing => widget.income != null;

  @override
  void dispose() {
    _source.dispose();
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _selectEarnedDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _earnedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Select earned date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColor.primary,
              surface: AppColor.surfaceDark,
              onSurface: AppColor.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate != null) {
      setState(() {
        _earnedDate = selectedDate;
      });
    }
  }

  String get _formattedEarnedDate {
    return '${_earnedDate.day.toString().padLeft(2, '0')}/'
        '${_earnedDate.month.toString().padLeft(2, '0')}/'
        '${_earnedDate.year}';
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final source = _source.text.trim();
    final description = _description.text.trim();
    final amount = double.parse(_amount.text);

    final success = _isEditing
        ? await widget.provider.updateIncome(
            context: context,
            income: widget.income!.copyWith(
              source: source,
              description: description,
              amount: amount,
              earnedDate: _earnedDate,
            ),
          )
        : await widget.provider.addIncome(
            context: context,
            source: source,
            description: description,
            amount: amount,
            earnedDate: _earnedDate,
          );

    if (!mounted) return;
    // Stay open on failure so the typed data is not lost.
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() => _isSubmitting = false);
    }
  }

  OutlineInputBorder _border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  InputDecoration _decoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: AppColor.textGrey),
      floatingLabelStyle: const TextStyle(color: AppColor.primary),
      hintStyle: const TextStyle(color: AppColor.textGrey),
      prefixIcon: Icon(icon, color: AppColor.primary, size: 20),
      filled: true,
      fillColor: AppColor.surfaceCard,
      contentPadding: const EdgeInsets.all(18),
      enabledBorder: _border(AppColor.creditBorder),
      focusedBorder: _border(AppColor.primary, 1.5),
      errorBorder: _border(AppColor.paletteRed),
      focusedErrorBorder: _border(AppColor.paletteRed, 1.5),
      errorStyle: const TextStyle(color: AppColor.paletteRed),
    );
  }

  @override
  Widget build(BuildContext context) {
    const inputStyle = TextStyle(color: AppColor.textPrimary);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColor.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit income' : 'Add income',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColor.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColor.textGrey),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Amount is the main field, so it gets its own centered card.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColor.surfaceCardAlt, AppColor.surfaceNavy],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.22),
                ),
              ),
              child: Column(
                children: [
                  const Text(
                    'Amount (₹)',
                    style: TextStyle(color: AppColor.textSecondary),
                  ),
                  TextFormField(
                    controller: _amount,
                    autofocus: !_isEditing,
                    textAlign: TextAlign.center,
                    cursorColor: AppColor.primary,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: AppColor.primary,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: '0.00',
                      hintStyle: TextStyle(
                        color: AppColor.primary.withValues(alpha: 0.3),
                      ),
                      errorStyle: const TextStyle(color: AppColor.paletteRed),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    validator: (v) {
                      final amount = double.tryParse(v ?? '');
                      return amount == null || amount <= 0
                          ? 'Enter an amount above 0'
                          : null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _source,
              style: inputStyle,
              cursorColor: AppColor.primary,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: _decoration(
                'Source',
                Icons.account_balance_wallet_outlined,
                hint: 'Salary, freelancing',
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter the income source' : null,
            ),

            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              style: inputStyle,
              cursorColor: AppColor.primary,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              decoration: _decoration(
                'Description (optional)',
                Icons.description_outlined,
              ),
            ),
            const SizedBox(height: 14),

            InkWell(
              onTap: _isSubmitting ? null : _selectEarnedDate,
              borderRadius: BorderRadius.circular(16),
              child: InputDecorator(
                decoration: _decoration(
                  'Earned date',
                  Icons.calendar_month_outlined,
                ).copyWith(
                  suffixIcon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColor.textGrey,
                  ),
                ),
                child: Text(
                  _formattedEarnedDate,
                  style: const TextStyle(
                    color: AppColor.textPrimary,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: AppColor.black,
                disabledBackgroundColor: AppColor.primary.withValues(
                  alpha: 0.35,
                ),
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColor.primary,
                      ),
                    )
                  : Text(_isEditing ? 'Save changes' : 'Add income'),
            ),
          ],
        ),
      ),
    );
  }
}
