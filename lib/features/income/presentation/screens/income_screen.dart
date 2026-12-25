import 'package:expence_app/core/widgets/long_press_message.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/utils/compact_number_formatter.dart';
import '../../data/models/income_model.dart';
import '../providers/income_provider.dart';
import '../widgets/income_form_dialog.dart';
import '../widgets/income_tile.dart';

class IncomeScreen extends StatelessWidget {
  const IncomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.surfaceDark,
      appBar: AppBar(
        title: const Text(
          'Income',
          style: TextStyle(
            color: AppColor.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
        backgroundColor: AppColor.surfaceDark,
        foregroundColor: AppColor.textPrimary,
        surfaceTintColor: AppColor.transparent,
      ),
      body: RefreshIndicator(
        color: AppColor.primary,
        backgroundColor: AppColor.surfaceCard,
        onRefresh: context.read<IncomeProvider>().fetchIncomes,
        child: Selector<IncomeProvider, bool>(
          selector: (_, p) => p.isLoading && p.incomes.isEmpty,
          builder: (_, loading, content) => loading
              ? const Center(
            child: CircularProgressIndicator(color: AppColor.primary),
          )
              : content!,
          child: const CustomScrollView(
            physics: AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _SummaryCard()),
              _IncomeList(),
              SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.black,
        onPressed: () => IncomeFormDialog.show(context),
        icon: const Icon(Icons.add),
        label: const Text(
          'Add income',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context) {
    return Selector<IncomeProvider, ({double total, double month, int count})>(
      selector: (_, p) => (
      total: p.totalIncome,
      month: p.getThisMonthIncome,
      count: p.totalIncomeRecords,
      ),
      builder: (_, data, __) => Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColor.surfaceCardAlt, AppColor.surfaceNavy],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColor.primary.withValues(alpha: 0.22),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: AppColor.primary,
                ),
                SizedBox(width: 8),
                Text(
                  'Total income',
                  style: TextStyle(color: AppColor.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: LongPressMessage(
                message: data.total.toStringAsFixed(2),
                child: Text(
                  CompactNumberFormatter.format(data.total),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: LongPressMessage(
                    message: data.month.toStringAsFixed(2),
                    child: _Stat(
                      label: 'This month',
                      value: CompactNumberFormatter.format(data.month),
                      color: AppColor.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    label: 'Records',
                    value: '${data.count}',
                    color: AppColor.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColor.surfaceDark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColor.textGrey),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeList extends StatelessWidget {
  const _IncomeList();

  Future<void> _confirmDelete(BuildContext context, IncomeModel income) async {
    final provider = context.read<IncomeProvider>();
    // Capture the screen's context: the tile may be gone after deleting.
    final screenContext = Scaffold.of(context).context;

    final confirmed = await showDialog<bool>(
      context: screenContext,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColor.surfaceCard,
        title: const Text(
          'Delete income?',
          style: TextStyle(color: AppColor.textPrimary),
        ),
        content: Text(
          '${income.source}, ${CompactNumberFormatter.format(income.amount)}',
          style: const TextStyle(color: AppColor.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColor.textGrey),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColor.paletteRed),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && screenContext.mounted) {
      await provider.deleteIncome(context: screenContext, incomeId: income.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Selector<IncomeProvider, List<IncomeModel>>(
      selector: (_, p) => p.incomes,
      builder: (_, incomes, __) {
        if (incomes.isEmpty) {
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.savings_outlined, size: 56, color: AppColor.primary),
                SizedBox(height: 12),
                Text(
                  'No income yet',
                  style: TextStyle(fontSize: 18, color: AppColor.textPrimary),
                ),
                SizedBox(height: 4),
                Text(
                  'Tap “Add income” to record your first one.',
                  style: TextStyle(color: AppColor.textGrey),
                ),
              ],
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.builder(
            itemCount: incomes.length,
            itemBuilder: (context, index) {
              final income = incomes[index];
              // The list is sorted, so a header goes where the month changes.
              final showMonth =
                  index == 0 ||
                      !DateUtils.isSameMonth(
                        incomes[index - 1].dateAdded,
                        income.dateAdded,
                      );

              return Column(
                key: ValueKey(income.id),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showMonth)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                      child: Row(
                        children: [
                          Text(
                            DateFormat('MMMM yyyy').format(income.dateAdded),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColor.textLight,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Divider(color: AppColor.creditBorder),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: IncomeTile(
                      income: income,
                      onEdit: () =>
                          IncomeFormDialog.show(context, income: income),
                      onDelete: () => _confirmDelete(context, income),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}