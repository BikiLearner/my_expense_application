import 'package:expence_app/core/constants/date_constant.dart';
import 'package:expence_app/core/utils/compact_number_formatter.dart';
import 'package:expence_app/core/widgets/long_press_message.dart';
import 'package:expence_app/features/creditCardManagement/presentation/screens/credit_card_screen.dart';
import 'package:expence_app/features/history/presentation/provider/history_page_provider.dart';
import 'package:expence_app/features/history/presentation/widgets/bank_monthly_break_down_screen.dart';
import 'package:expence_app/features/history/presentation/widgets/expense_type_breakdown_screen.dart';
import 'package:expence_app/features/history/presentation/widgets/grandTotalWidgets/year_selector.dart';
import 'package:expence_app/shared/enums/expense_type.dart';
import 'package:expence_app/shared/providers/home_navigation_provider.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../shared/models/month_stats.dart';
import '../../../../../shared/models/year_stats.dart';
import '../../../../../shared/widgets/custom_popup_menu.dart';
import '../../../../bank/presentation/provider/bank_provider.dart';
import '../../../../bank/presentation/screens/bank_list_page.dart';
import '../monthly_expense_page.dart';
import 'history_quick_stat_card.dart';
import 'history_stat_item.dart';
import 'month_selector.dart';
import 'no_expense_for_month_widget.dart';

class GrandTotalBanner extends StatelessWidget {
  const GrandTotalBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final providerHistory = context.read<HistoryPageProvider>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 420; // recommended breakpoint

    final monthKey =
        '${providerHistory.selectedYear}-${providerHistory.selectedMonth.toString().padLeft(2, '0')}';

    final label = DateFormat(
      'MMMM yyyy',
    ).format(DateTime.parse("$monthKey-01"));

    return Selector<HistoryPageProvider, (YearStats?, MonthStats?, int)>(
      selector: (_, provider) => (
        provider.yearStats,
        provider.monthStats,
        provider.daysInSelectedMonth,
      ),
      builder: (context, stats, child) {
        final YearStats? yearStats = stats.$1;
        final MonthStats? monthStats = stats.$2;
        final int totalDays = stats.$3;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColor.gradientStart,
                AppColor.gradientEnd,
                AppColor.gradientStart,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  isSmallScreen
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            YearSelector(
                              selectedYear: int.parse(
                                providerHistory.selectedYear,
                              ),
                              onYearSelected: (int newYear) {
                                providerHistory.setYear(newYear.toString());
                                providerHistory.refresh();
                              },
                            ),
                            const SizedBox(height: 8),
                            MonthSelector(
                              selectedMonth: providerHistory.selectedMonth,
                              onMonthSelected: (int newMonth) {
                                providerHistory.setMonth(newMonth);
                                providerHistory.refresh();
                              },
                            ),
                          ],
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            YearSelector(
                              selectedYear: int.parse(
                                providerHistory.selectedYear,
                              ),
                              onYearSelected: (int newYear) {
                                providerHistory.setYear(newYear.toString());
                                providerHistory.refresh();
                              },
                            ),
                            const SizedBox(width: 12),
                            MonthSelector(
                              selectedMonth: providerHistory.selectedMonth,
                              onMonthSelected: (int newMonth) {
                                providerHistory.setMonth(newMonth);
                                providerHistory.refresh();
                              },
                            ),
                          ],
                        ),

                  Row(
                    children: [
                      GestureDetector(
                        onTap: context
                            .read<HomeNavigationProvider>()
                            .toggleScreen,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.flip,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: providerHistory.refresh,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.refresh,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CustomActionPopupMenu(
                        // 1. Define the items you want for THIS specific screen
                        items: const [
                          PopupActionItem(
                            value: 'view_month_Bank_Details',
                            title: 'View Month Bank Breakdown',
                            icon: Icons.receipt_long,
                            color: Colors.blueAccent,
                          ),
                          PopupActionItem(
                            value: 'bank_details',
                            title: 'Bank Details',
                            icon: Icons.currency_bitcoin,
                            color: Colors.greenAccent,
                          ),
                          PopupActionItem(
                            value: 'credit_card',
                            title: 'Credit cards',
                            icon: Icons.credit_card,
                            color: AppColor
                                .creditAccent, // Or any color you prefer
                          ),
                          PopupActionItem(
                            value: 'income',
                            title: 'Income',
                            icon: Icons.account_balance_wallet_outlined,
                            color: Colors.green,
                          ),
                        ],
                        // 2. Handle what happens when an item is tapped
                        onSelected: (String value) {
                          if (value == 'view_month_Bank_Details') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BankMonthlyBreakdownScreen(
                                  year: providerHistory.selectedYear,
                                ),
                              ),
                            );
                          } else if (value == 'bank_details') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BankPage(),
                              ),
                            );
                          } else if (value == 'credit_card') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CreditCardScreen(),
                              ),
                            );
                          }
                          else if (value == 'income') {
                            context.push(AppRoutes.income);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (monthStats == null)
                NoExpenseForMonth(
                  month: DateConstants.monthName(providerHistory.selectedMonth),
                  year: providerHistory.selectedYear,
                )
              else
                _buildHistoryStats(
                  context: context,
                  providerHistory: providerHistory,
                  monthStats: monthStats,
                  yearStats: yearStats!,
                  totalDays: totalDays,
                  monthKey: monthKey,
                  label: label,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryStats({
    required BuildContext context,
    required HistoryPageProvider providerHistory,
    required MonthStats monthStats,
    required YearStats yearStats,
    required int totalDays,
    required String monthKey,
    required String label,
  }) {
    return Column(
      children: [
        // ================= MONTH TOTAL =================
        Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "${DateConstants.monthName(providerHistory.selectedMonth)} • Expense",
                  style: TextStyle(
                    color: Colors.grey[300],
                    fontSize: 14,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            LongPressMessage(
              message: monthStats.grandTotal.toStringAsFixed(0),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          MonthlyExpensePage(label: label, monthKey: monthKey),
                    ),
                  );
                },
                child: Text(
                  CompactNumberFormatter.format(monthStats.grandTotal),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -1,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 6),

            Text(
              "${providerHistory.selectedYear} expenses : "
              "₹${CompactNumberFormatter.format(yearStats.grandTotal)}",
              style: const TextStyle(
                color: Color(0xFF64FFDA),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 6),
          ],
        ),

        const SizedBox(height: 16),

        // ================= YEAR / BALANCE / DAYS =================
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              HistoryStatItem(
                icon: Icons.trending_down,
                label: "Expenses",
                value: CompactNumberFormatter.format(yearStats.grandTotal),
                color: Colors.redAccent,
                onTap: () {},
              ),

              _buildDivider(),

              Selector<BankProvider, double>(
                selector: (_, provider) => provider.totalBankBalance,
                builder: (_, total, __) {
                  return LongPressMessage(
                    message: total.toStringAsFixed(0),
                    child: HistoryStatItem(
                      icon: total >= 0
                          ? Icons.account_balance_wallet
                          : Icons.warning,
                      label: "Money Left",
                      value: CompactNumberFormatter.format(total),
                      color: total >= 0 ? Colors.greenAccent : Colors.redAccent,
                      onTap: () {
                        context.push(AppRoutes.bank);
                      },
                    ),
                  );
                },
              ),

              _buildDivider(),

              HistoryStatItem(
                icon: Icons.calendar_today,
                label: "Days",
                value: "$totalDays",
                color: const Color(0xFF64FFDA),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          MonthlyExpensePage(label: label, monthKey: monthKey),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // ================= EXPENSE TYPES =================
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              LongPressMessage(
                message: monthStats.saving.toStringAsFixed(0),
                child: HistoryStatItem(
                  icon: Icons.savings_outlined,
                  label: "Saving",
                  value: CompactNumberFormatter.format(monthStats.saving),
                  extraWidget: HistoryQuickStatCard(
                    icon: Icons.trending_up,
                    label: 'Avg = ',
                    value: (monthStats.saving / totalDays).toStringAsFixed(0),
                    color: Colors.greenAccent,
                  ),
                  color: Colors.greenAccent,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExpenseTypeBreakdownScreen(
                          type: ExpenseType.saving,
                          monthKey: monthKey,
                        ),
                      ),
                    );
                  },
                ),
              ),

              _buildDivider(),

              LongPressMessage(
                message: monthStats.luxury.toStringAsFixed(0),
                child: HistoryStatItem(
                  icon: Icons.auto_awesome_outlined,
                  label: "Luxury",
                  value: CompactNumberFormatter.format(monthStats.luxury),
                  extraWidget: HistoryQuickStatCard(
                    icon: Icons.trending_up,
                    label: 'Avg = ',
                    value: (monthStats.luxury / totalDays).toStringAsFixed(0),
                    color: Colors.pinkAccent,
                  ),
                  color: Colors.pinkAccent,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExpenseTypeBreakdownScreen(
                          type: ExpenseType.luxury,
                          monthKey: monthKey,
                        ),
                      ),
                    );
                  },
                ),
              ),

              _buildDivider(),

              LongPressMessage(
                message: monthStats.needed.toStringAsFixed(0),
                child: HistoryStatItem(
                  icon: Icons.shopping_cart_outlined,
                  label: "Needed",
                  value: CompactNumberFormatter.format(monthStats.needed),
                  extraWidget: HistoryQuickStatCard(
                    icon: Icons.trending_up,
                    label: 'Avg = ',
                    value: (monthStats.needed / totalDays).toStringAsFixed(0),
                    color: Colors.orangeAccent,
                  ),
                  color: Colors.orangeAccent,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExpenseTypeBreakdownScreen(
                          type: ExpenseType.needed,
                          monthKey: monthKey,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withOpacity(0.2),
    );
  }
}
