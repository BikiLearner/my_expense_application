
import 'package:flutter/material.dart';
import 'package:expence_app/shared/enums/expense_type.dart';
import 'package:expence_app/features/bank/presentation/provider/bank_provider.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_color.dart';
import '../../features/creditCardManagement/data/model/credit_card_expense_item_model.dart';
import '../../features/expense/data/model/expense_items.dart';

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


  Map<String, dynamic>? get metadata {
    if (expense != null) {
      return expense!.metadata;
    }

    return null;
  }
  bool get isCreditExpense => creditExpense != null;

  String get title =>
      isCreditExpense ? creditExpense!.title : expense!.title;

  double get amount =>
      isCreditExpense ? creditExpense!.amount : expense!.amount;

  String get description => isCreditExpense
      ? creditExpense!.description
      : expense!.description;

  ExpenseType get type =>
      isCreditExpense ? creditExpense!.type : expense!.type;

  DateTime get createdAt =>
      isCreditExpense ? creditExpense!.createdAt : expense!.createdAt;

  DateTime get expenseDate => isCreditExpense
      ? creditExpense!.purchaseDate
      : DateTime.parse(expense!.dateId);

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')} '
        '${_month(date.month)} ${date.year}';
  }

  String formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  String _month(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return months[month - 1];
  }

  String formatAmount(double value) {
    return '₹${value.toStringAsFixed(2)}';
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final accent = type.color;

    return Scaffold(
      backgroundColor: AppColor.surfaceDeep,
      appBar: AppBar(
        backgroundColor: AppColor.surfaceDeep,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Transaction Details',
          style: TextStyle(
            color: AppColor.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(
          color: AppColor.textPrimary,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _amountHeader(accent),

            const SizedBox(height: 26),

            _sectionTitle('Transaction information'),

            const SizedBox(height: 12),

            _infoCard([
              _infoRow(
                Icons.receipt_long_outlined,
                'Transaction name',
                title,
              ),
              _infoRow(
                Icons.category_outlined,
                'Category',
                _capitalize(type.name),
                valueColor: accent,
              ),
              _infoRow(
                Icons.calendar_month_outlined,
                isCreditExpense ? 'Purchase date' : 'Expense date',
                formatDate(expenseDate),
              ),
              _infoRow(
                Icons.access_time,
                'Created on',
                '${formatDate(createdAt)} · ${formatTime(createdAt)}',
                isLast: true,
              ),
            ]),

            const SizedBox(height: 22),

            _sectionTitle(
              isCreditExpense
                  ? 'Credit card information'
                  : 'Payment information',
            ),

            const SizedBox(height: 12),

            if (isCreditExpense)
              _creditInformation()
            else
              _normalInformation(context),

            if (metadata != null && metadata!.isNotEmpty) ...[
              const SizedBox(height: 22),
              _sectionTitle('Additional details'),
              const SizedBox(height: 12),
              _metadataSection(),
            ],

            if (description.trim().isNotEmpty) ...[
              const SizedBox(height: 22),
              _sectionTitle('Description'),
              const SizedBox(height: 12),
              _descriptionCard(),
            ],
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // AMOUNT HEADER
  // --------------------------------------------------

  Widget _amountHeader(Color accent) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF202630),
            Color(0xFF141820),
            Color(0xFF101318),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              type.icon,
              color: accent,
              size: 28,
            ),
          ),

          const SizedBox(height: 16),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColor.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'TOTAL AMOUNT',
            style: TextStyle(
              color: AppColor.textGrey.withValues(alpha: 0.9),
              fontSize: 10,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            formatAmount(amount),
            style: const TextStyle(
              color: AppColor.textPrimary,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: accent.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isCreditExpense
                      ? Icons.credit_card
                      : Icons.account_balance_wallet_outlined,
                  size: 14,
                  color: accent,
                ),
                const SizedBox(width: 7),
                Text(
                  isCreditExpense
                      ? 'Credit Card Expense'
                      : 'Regular Expense',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SECTION TITLE
  // --------------------------------------------------

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColor.textLight,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  // --------------------------------------------------
  // INFORMATION CARD
  // --------------------------------------------------

  Widget _infoCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColor.surfaceSlate,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColor.creditBorder,
        ),
      ),
      child: Column(children: children),
    );
  }

  // --------------------------------------------------
  // INFORMATION ROW
  // --------------------------------------------------

  Widget _infoRow(
      IconData icon,
      String label,
      String value, {
        Color? valueColor,
        bool isLast = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColor.surfaceDark,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: AppColor.textGrey,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColor.textGrey,
                    fontSize: 13,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: valueColor ?? AppColor.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          if (!isLast) ...[
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ],
        ],
      ),
    );
  }

  // --------------------------------------------------
  // CREDIT EXPENSE INFORMATION
  // --------------------------------------------------

  Widget _creditInformation() {
    final item = creditExpense!;

    return _infoCard([
      _infoRow(
        Icons.credit_card_outlined,
        'Transaction amount',
        formatAmount(item.amount),
      ),
      _infoRow(
        Icons.people_outline,
        'Split count',
        item.split > 0 ? '${item.split} people' : 'No split',
      ),
      _infoRow(
        Icons.person_outline,
        'Your share',
        formatAmount(item.personalAmount),
        valueColor: AppColor.primary,
        isLast: true,
      ),
    ]);
  }

  // --------------------------------------------------
  // NORMAL EXPENSE INFORMATION
  // --------------------------------------------------

  Widget _normalInformation(BuildContext context) {
    final item = expense!;

    final paymentMethod = context
        .read<BankProvider>()
        .getTransactionBankName(item.transactionType);

    return _infoCard([
      _infoRow(
        Icons.account_balance_wallet_outlined,
        'Payment method',
        paymentMethod,
        valueColor: AppColor.primary,
      ),
      _infoRow(
        Icons.calendar_today_outlined,
        'Date ID',
        item.dateId,
        isLast: true,
      ),
    ]);
  }

  // --------------------------------------------------
  // DESCRIPTION
  // --------------------------------------------------

  Widget _descriptionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColor.surfaceSlate,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColor.creditBorder,
        ),
      ),
      child: Text(
        description,
        style: const TextStyle(
          color: AppColor.textSecondary,
          fontSize: 13,
          height: 1.6,
        ),
      ),
    );
  }

  Widget _metadataSection() {
    final data = metadata;

    if (data == null || data.isEmpty) {
      return const SizedBox.shrink();
    }

    return _infoCard(
      data.entries.map((entry) {
        return _infoRow(
          Icons.info_outline,
          _formatMetadataKey(entry.key),
          entry.value?.toString() ?? '-',
        );
      }).toList(),
    );
  }

  String _formatMetadataKey(String key) {
    return key
        .replaceAllMapped(
      RegExp(r'([A-Z])'),
          (match) => ' ${match.group(0)}',
    )
        .replaceAll('_', ' ')
        .trim()
        .split(' ')
        .map((word) =>
    word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}
