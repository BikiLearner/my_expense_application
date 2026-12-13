import 'package:flutter/material.dart';
import 'package:expence_app/shared/enums/expense_type.dart';
import 'package:expence_app/features/bank/presentation/provider/bank_provider.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_color.dart';
import '../../features/creditCardManagement/data/model/credit_card_expense_item_model.dart';
import '../../features/creditCardManagement/presentation/provider/credit_card_and_billing_provider.dart';
import '../../features/expense/data/model/expense_items.dart';
import 'metadata_action.dart';
class ExpenseDetailsScreen extends StatelessWidget {
  final ExpenseItem? expense;
  final CreditExpenseItem? creditExpense;

  const ExpenseDetailsScreen.expense({
    super.key,
    required ExpenseItem item,
  })  : expense = item,
        creditExpense = null;

  const ExpenseDetailsScreen.credit({
    super.key,
    required CreditExpenseItem item,
  })  : creditExpense = item,
        expense = null;

  Map<String, dynamic>? get metadata => expense?.metadata;
  bool get isCreditExpense => creditExpense != null;
  String get title => creditExpense?.title ?? expense!.title;
  double get amount => creditExpense?.amount ?? expense!.amount;
  String get description => creditExpense?.description ?? expense!.description;
  ExpenseType get type => creditExpense?.type ?? expense!.type;
  DateTime get createdAt => creditExpense?.createdAt ?? expense!.createdAt;
  DateTime get expenseDate =>
      creditExpense?.purchaseDate ?? DateTime.parse(expense!.dateId);

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

  String formatTime(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  /// Indian digit grouping: ₹1,23,456.00
  String formatAmount(double value) {
    final parts = value.abs().toStringAsFixed(2).split('.');
    var whole = parts[0];
    if (whole.length > 3) {
      final head = whole.substring(0, whole.length - 3).replaceAllMapped(
          RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
      whole = '$head,${whole.substring(whole.length - 3)}';
    }
    return '${value < 0 ? '-' : ''}₹$whole.${parts[1]}';
  }

  String _words(String key) => key
      .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[0]}')
      .replaceAll('_', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.surfaceDeep,
      appBar: AppBar(
        backgroundColor: AppColor.surfaceDeep,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColor.textPrimary),
        title: const Text(
          'Transaction details',
          style: TextStyle(
            color: AppColor.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          children: [
            _receipt(),
            _heading(isCreditExpense ? 'Card payment' : 'Payment'),
            _card(_paymentRows(context)),
            if (metadata?.isNotEmpty ?? false) ...[
              _heading('Additional details'),
              _card(_metadataRows(context)),
            ],
            if (description.trim().isNotEmpty) ...[
              _heading('Note'),
              _card([
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(
                      description,
                      style: const TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
              ]),
            ],
            const SizedBox(height: 20),
            Text(
              'Added on ${formatDate(createdAt)} at ${formatTime(createdAt)}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColor.textGrey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // Receipt-style header: the one bold element on the screen.
  Widget _receipt() {
    final accent = type.color;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
                accent.withValues(alpha: 0.22), AppColor.surfaceSlate),
            AppColor.surfaceSlate,
          ],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 26),
          CircleAvatar(
            radius: 28,
            backgroundColor: accent,
            child: Icon(type.icon, color: AppColor.surfaceDeep, size: 28),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColor.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatAmount(amount),
                style: const TextStyle(
                  color: AppColor.textPrimary,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          _tearLine(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Row(
              children: [
                _stat('Category', _words(type.name), accent),
                _stat(isCreditExpense ? 'Purchased' : 'Spent on',
                    formatDate(expenseDate), AppColor.textPrimary),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tearLine() {
    const notch = CircleAvatar(
      radius: 10,
      backgroundColor: AppColor.surfaceDeep,
    );

    return Row(
      children: [
        Transform.translate(offset: const Offset(-10, 0), child: notch),
        Expanded(
          child: LayoutBuilder(
            builder: (_, box) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                (box.maxWidth / 11).floor(),
                    (_) => Container(
                  width: 6,
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
              ),
            ),
          ),
        ),
        Transform.translate(offset: const Offset(10, 0), child: notch),
      ],
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label,
              style: const TextStyle(color: AppColor.textGrey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: color, fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColor.textLight,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  // Material (not Container) so the tap ripple is visible.
  Widget _card(List<Widget> rows) => Material(
    color: AppColor.surfaceSlate,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: AppColor.creditBorder),
    ),
    child: Column(children: rows),
  );

  Widget _row(
      IconData icon,
      String label,
      String value, {
        Color? valueColor,
        VoidCallback? onTap,
      }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColor.textGrey),
            const SizedBox(width: 12),
            Text(label,
                style:
                const TextStyle(color: AppColor.textGrey, fontSize: 13)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: valueColor ?? AppColor.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right,
                  size: 20, color: AppColor.primary),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _paymentRows(BuildContext context) {
    final credit = creditExpense;

    if (credit != null) {
      return [
        _row(
          Icons.people_outline,
          'Split',
          credit.split > 0 ? '${credit.split} people' : 'Not split',
        ),
        _row(
          Icons.person_outline,
          'Your share',
          formatAmount(credit.personalAmount),
          valueColor: AppColor.primary,
        ),
      ];
    }

    return [
      _row(
        Icons.account_balance_wallet_outlined,
        'Paid with',
        context
            .read<BankProvider>()
            .getTransactionBankName(expense!.transactionType),
        valueColor: AppColor.primary,
      ),
    ];
  }

  List<Widget> _metadataRows(BuildContext context) {
    final data = metadata!;
    final cards = context.watch<CreditCardAndBillingProvider>().creditCards;

    // 'type' only decides where a tap goes, so it isn't shown
    // unless it is the only thing there.
    final entries = data.entries
        .where((e) => e.key != 'type' || data.length == 1)
        .toList();

    return entries.map((entry) {
      var label = _words(entry.key);
      var value = entry.value?.toString() ?? '-';
      var icon = Icons.info_outline;

      if (entry.key == 'cardId') {
        final matches = cards.where((c) => c.creditCardId == value);
        label = 'Credit card';
        value = matches.isEmpty ? 'Unknown card' : matches.first.cardName;
        icon = Icons.credit_card;
      }

      return _row(
        icon,
        label,
        value,
        onTap: () => MetadataActions.open(
          context,
          MetadataTap(data: data, key: entry.key, label: label, value: value),
        ),
      );
    }).toList();
  }
}