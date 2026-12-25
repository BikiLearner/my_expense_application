import 'package:expence_app/core/constants/date_constant.dart';
import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/core/utils/compact_number_formatter.dart';
import 'package:expence_app/core/widgets/long_press_message.dart';
import 'package:expence_app/features/expense/data/model/expense_items.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/enums/expense_type.dart';
import '../../../shared/providers/category_provider.dart';
import '../../creditCardManagement/data/model/credit_card_expense_item_model.dart';
import '../data/model/category_details_breakdown_model.dart';

class CategoryDetailScreen extends StatelessWidget {
  final List<ExpenseItem> normalExpenses;
  final List<CreditExpenseItem> creditCardExpenses;

  const CategoryDetailScreen({
    super.key,
    this.normalExpenses = const [],
    this.creditCardExpenses = const [],
  });

  @override
  Widget build(BuildContext context) {
    final categories = CategoryDetailsBreakdownModel.calculate(
      registeredCategories: context.read<CategoryProvider>().categories,
      normalExpenses: normalExpenses,
      creditCardExpenses: creditCardExpenses,
    )..sort((a, b) => b.total.compareTo(a.total));

    final total = CategoryDetailsBreakdownModel.getOverallTotal(categories);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'All Categories',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '${categories.length} categories tracked',
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              ),
            );
          }
          final category = categories[i - 1];

          return _buildCategoryCard(
            context: context,
            category: category,
            i: i,
            overallTotal: total,
            onTap: () {
              _showCategoryDetails(context, category);
            },
          );
        },
      ),
    );
  }

  Widget _buildCategoryCard({
    required BuildContext context,
    required CategoryDetailsBreakdownModel category,
    required int i,
    required double overallTotal,
    required VoidCallback onTap,
  }) {
    final color = AppColor.getColorUsingString(category.categoryName);
    final pct = overallTotal == 0 ? 0.0 : category.total / overallTotal;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF141420),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.15)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        '#$i',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.categoryName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: pct.clamp(0.0, 1.0),
                          backgroundColor: Colors.white.withOpacity(0.05),
                          color: color,
                          minHeight: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      LongPressMessage(
                        message: category.total.toStringAsFixed(2),
                        child: Text(
                          '₹${CompactNumberFormatter.format(category.total)}',
                          style: TextStyle(
                            color: color,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${(pct * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, color: Colors.white38),
                ],
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  _buildTypePercentage(
                    ExpenseType.needed.label,
                    category.neededPercentage,
                    ExpenseType.needed.color,
                  ),
                  const SizedBox(width: 12),
                  _buildTypePercentage(
                    ExpenseType.luxury.label,
                    category.luxuryPercentage,
                    ExpenseType.luxury.color,
                  ),
                  const SizedBox(width: 12),
                  _buildTypePercentage(
                    ExpenseType.saving.label,
                    category.savingPercentage,
                    ExpenseType.saving.color,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypePercentage(String title, double percentage, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
          const SizedBox(height: 5),
          Text(
            '${(percentage * 100).toStringAsFixed(1)}%',
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _showCategoryDetails(
    BuildContext context,
    CategoryDetailsBreakdownModel category,
  ) {
    final color = AppColor.getColorUsingString(category.categoryName);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, controller) {
            final items = category.items;
            final count = items.length;
            final average = count == 0 ? 0.0 : category.total / count;
            final largest = items.fold<double>(
              0,
              (max, e) => e.amount > max ? e.amount : max,
            );

            return Material(
              color: _surface,
              clipBehavior: Clip.antiAlias,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    category.categoryName,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  LongPressMessage(
                    message: category.total.toStringAsFixed(2),
                    child: Text(
                      _money(category.total),
                      style: TextStyle(
                        color: color,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _statTile('Entries', '$count'),
                      const SizedBox(width: 8),
                      _statTile(
                        'Average',
                        CompactNumberFormatter.format(average),
                      ),
                      const SizedBox(width: 8),
                      _statTile(
                        'Largest',
                        CompactNumberFormatter.format(largest),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _statTile(
                        'Cash / bank',
                        CompactNumberFormatter.format(category.normalTotal),
                      ),
                      const SizedBox(width: 8),
                      _statTile(
                        'Credit card',
                        CompactNumberFormatter.format(category.creditCardTotal),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _buildTypePercentage(
                        ExpenseType.needed.label,
                        category.neededPercentage,
                        ExpenseType.needed.color,
                      ),
                      _buildTypePercentage(
                        ExpenseType.luxury.label,
                        category.luxuryPercentage,
                        ExpenseType.luxury.color,
                      ),
                      _buildTypePercentage(
                        ExpenseType.saving.label,
                        category.savingPercentage,
                        ExpenseType.saving.color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Transactions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final item in items) _expenseTile(item),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _statTile(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _expenseTile(CategoryDetailsBreakdownModel item) {
    final (typeName, typeColor) = switch (item.type) {
      ExpenseType.needed => ('Needed', _needed),
      ExpenseType.luxury => ('Luxury', _luxury),
      ExpenseType.saving => ('Saving', _saving),
      _ => ('Other', Colors.grey),
    };
    final isCard = item.source == CategoryExpenseSource.creditCard;
    final description = item.description?.trim() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            isCard
                ? Icons.credit_card_rounded
                : Icons.account_balance_wallet_rounded,
            color: typeColor,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description.isEmpty ? 'No Description' : description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateConstants.fullDate(item.date!)}, ${isCard ? 'Credit card' : 'Cash / bank'}',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CompactNumberFormatter.format(item.amount),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(typeName, style: TextStyle(color: typeColor, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

const _surface = Color(0xFF141420);
const _needed = Color(0xFF35B6A0);
const _luxury = Color(0xFFFF9F43);
const _saving = Color(0xFF6C9CFF);

String _money(double amount) => '₹${CompactNumberFormatter.format(amount)}';
