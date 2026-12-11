import 'package:expence_app/core/constants/date_constant.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../shared/enums/expense_type.dart';
import '../../../../shared/widgets/expense_details_screen.dart';
import '../../data/model/credit_card_expense_item_model.dart';
import 'delete_credit_expense_dialog.dart';
import 'edit_credit_expense_dialog.dart';

class CreditExpenseItemTile extends StatelessWidget {
  final CreditExpenseItem expenseItem;
  final String? creditCardId;
  final String? billingCycleId;
  final bool toShow;

  const CreditExpenseItemTile({
    super.key,
    required this.expenseItem,
    required this.toShow,
    this.creditCardId,
    this.billingCycleId,
  });

  @override
  Widget build(BuildContext context) {
    final ExpenseType type = expenseItem.type;

    return InkWell(
      onTap: (){
        context.push(
          AppRoutes.expenseDetail,
          extra: ExpenseDetailsScreen.credit(
            item: expenseItem,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: BoxDecoration(
          color: AppColor.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: type.color.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: type.color.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // ICON
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: type.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: type.color.withOpacity(0.25)),
              ),
              child: Icon(type.icon, color: type.color),
            ),
            const SizedBox(width: 12),

            // TEXT
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    expenseItem.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  if (expenseItem.description.isNotEmpty && toShow) ...[
                    const SizedBox(height: 2),
                    Text(
                      expenseItem.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColor.textGrey,
                      ),
                    ),
                  ],
                  if (toShow) ...[
                    const SizedBox(height: 4),
                    Text(
                      DateConstants.ddMMyyyy(expenseItem.purchaseDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColor.textGrey,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            // AMOUNT
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 100),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  "₹${expenseItem.amount.toStringAsFixed(2)}",
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColor.textPrimary,
                  ),
                ),
              ),
            ),

            // ACTIONS
            IconButton(
              tooltip: 'Edit',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.edit_outlined, size: 20),
              color: AppColor.paletteAmber,
              onPressed: () => showDialog(
                context: context,
                builder: (_) => EditCreditExpenseDialog(expense: expenseItem),
              ),
            ),
            IconButton(
              tooltip: 'Delete',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.delete_outline, size: 20),
              color: AppColor.twRed,
              onPressed: () => showDialog(
                context: context,
                builder: (_) => DeleteCreditExpenseDialog(
                  expense: expenseItem,
                  creditCardId: creditCardId,
                  billingCycleId: billingCycleId,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}