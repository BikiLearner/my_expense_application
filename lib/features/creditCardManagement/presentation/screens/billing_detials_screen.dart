import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/features/creditCardManagement/data/model/billing_cycle_model.dart';
import 'package:expence_app/features/creditCardManagement/data/model/credit_card.dart';
import 'package:expence_app/features/creditCardManagement/presentation/widgets/credit_card_billing_cycle_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../shared/enums/billing_cycle_status.dart';
import '../../../../shared/widgets/navigation_card.dart';
import '../../../analytics/data/model/category_details_breakdown_model.dart';
import '../../data/model/credit_card_expense_item_model.dart';
import '../provider/credit_card_and_billing_provider.dart';
import '../provider/credit_card_details_provider.dart';
import '../widgets/credit_expense_item_tile.dart';

class BillingCycleDetailsScreen extends StatelessWidget {
  final CreditCardModel creditCard;
  final String billingCycleId;

  const BillingCycleDetailsScreen({
    super.key,
    required this.creditCard,
    required this.billingCycleId,
  });

  @override
  Widget build(BuildContext context) {
    final billingCycle = context
        .select<CreditCardAndBillingProvider, BillingCycleModel?>(
          (provider) =>
              provider.cycleById(creditCard.creditCardId, billingCycleId),
        );

    if (billingCycle == null) {
      return const Center(child: Text("No billing cycle details available"));
    }

    bool isCurrentCycle =
        billingCycle.status == BillingCycleStatus.active.value;

    return Scaffold(
      backgroundColor: AppColor.creditSurface,
      appBar: AppBar(
        backgroundColor: AppColor.creditSurface,
        elevation: 0,
        foregroundColor: AppColor.creditAccent,
        title: Text(
          isCurrentCycle ? "Current Billing Cycle" : "Billing Cycle",
          style: const TextStyle(
            color: AppColor.creditAccent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: ((billingCycle.isPaid ?? false))
          ? const SizedBox.shrink()
          : _payFab(context, billingCycle, isCurrentCycle),
      body: Column(
        children: [
          // 1. Billing summary
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: CreditCardBillingCycleCard(
              billingCycle: billingCycle,
              accent: AppColor.creditAccent,
              onTap: () {},
              showButton: false,
            ),
          ),

          // 2. Everything below gets remaining height
          Expanded(
            child:
                Selector<
                  CreditCardDetailsProvider,
                  ({
                    List<CreditExpenseItem> expenses,
                    bool isLoading,
                    String? error,
                  })
                >(
                  selector: (_, provider) => (
                    expenses: provider.expenseListForCycle(
                      billingCycle.billingCycleId,
                    ),
                    isLoading: provider.fetchingExpenses,
                    error: provider.expenseError,
                  ),
                  builder: (context, state, _) {
                    if (state.isLoading && state.expenses.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (state.error != null && state.expenses.isEmpty) {
                      return Center(child: Text(state.error!));
                    }

                    if (state.expenses.isEmpty) {
                      return const Center(child: Text('No expenses found'));
                    }

                    return Column(
                      children: [
                        // 3. Analytics navigation
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: NavigationCard(
                            title: 'Expense Analytics',
                            subtitle: 'Explore your spending breakdown',
                            icon: Icons.analytics_outlined,
                            accentColor: AppColor.creditAccent,
                            backgroundColor: AppColor.creditCard,
                            borderColor: AppColor.creditBorder,
                            onTap: () {
                              context.push(
                                AppRoutes.categoryDetails,
                                extra: {
                                  CategoryExpenseSource.creditCard.name: state.expenses,
                                },
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 18),

                        // 4. Transaction heading
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Transactions',
                                style: TextStyle(
                                  color: AppColor.creditAccent,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${state.expenses.length} expenses',
                                style: const TextStyle(
                                  color: AppColor.textGrey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // 5. Scrollable transaction list
                        Expanded(
                          child: _expenseList(
                            state.expenses,
                            billingCycle.billingCycleId,
                          ),
                        ),
                      ],
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _expenseList(List<CreditExpenseItem> expenses, String cycleId) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: expenses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final expense = expenses[index];

        return CreditExpenseItemTile(
          expenseItem: expense,
          toShow: true,
          creditCardId: creditCard.creditCardId,
          billingCycleId: cycleId,
        );
      },
    );
  }

  Widget _payFab(
    BuildContext context,
    BillingCycleModel billingCycle,
    bool isCurrentCycle,
  ) {
    return FloatingActionButton.extended(
      onPressed: () {
        context.push(
          AppRoutes.creditPayment,
          extra: (creditCard, billingCycle, isCurrentCycle),
        );
      },
      backgroundColor: AppColor.creditAccent,
      foregroundColor: AppColor.creditDark,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      icon: const Icon(Icons.payments_rounded),
      label: Text(
        'Pay ₹${billingCycle.totalAmount.toStringAsFixed(0)}',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    );
  }
}
