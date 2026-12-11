import 'package:expence_app/core/theme/app_color.dart';
import 'package:expence_app/features/creditCardManagement/data/model/billing_cycle_model.dart';
import 'package:expence_app/features/creditCardManagement/data/model/credit_card.dart';
import 'package:expence_app/features/creditCardManagement/presentation/widgets/credit_card_billing_cycle_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../shared/enums/billing_cycle_status.dart';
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: CreditCardBillingCycleCard(
              billingCycle: billingCycle,
              accent: AppColor.creditAccent,
              onTap: () {},
              showButton: false,
            ),
          ),
          const SizedBox(height: 16),

          Expanded(child: _expenseList(billingCycle)),
        ],
      ),
    );
  }

  Widget _expenseList(BillingCycleModel billingCycle) {
    return Selector<
        CreditCardDetailsProvider,
        ({
        List<CreditExpenseItem> expenses,
        bool isLoading,
        String? error,
        })
    >(
      selector: (_, provider) => (
      expenses: provider.expenseListForCycle(billingCycle.billingCycleId),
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
          return Center(
            child: Text(
              "No expenses found",
              style: TextStyle(
                color: AppColor.creditAccent.withOpacity(.5),
                fontSize: 15,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          itemCount: state.expenses.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final expense = state.expenses[index];

            return CreditExpenseItemTile(
              expenseItem: expense,
              toShow: true,
              creditCardId: creditCard.creditCardId,
              billingCycleId: billingCycle.billingCycleId,
            );
          },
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
          extra: (
            creditCard,
            billingCycle,
            isCurrentCycle,
          ),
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
