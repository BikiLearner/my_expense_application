// presentation/screens/expense_type_breakdown_credit_card_screen.dart
import 'package:expence_app/features/creditCardManagement/data/model/credit_card.dart';
import 'package:expence_app/features/creditCardManagement/presentation/provider/credit_card_and_billing_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../shared/enums/expense_type.dart';
import '../../../creditCardManagement/presentation/provider/credit_expense_provider.dart';

class ExpenseTypeBreakdownCreditCardScreen extends StatelessWidget {
  final ExpenseType type;

  const ExpenseTypeBreakdownCreditCardScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.creditSurface,
      appBar: AppBar(
        backgroundColor: AppColor.creditSurface,
        elevation: 0,
        foregroundColor: AppColor.creditAccent,
        title: Text(
          '${type.label} • Credit Cards',
          style: const TextStyle(
            color: AppColor.creditAccent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // body: Selector<CreditCardAndBillingProvider, (List<CreditCardModel>, double?)>(
      //   selector: (_, provider) =>
      //       (provider.creditCards, provider.totalExpense),
      //   builder: (context, data, _) {
      //     List<CreditCardModel> items = data.$1;
      //     double grandTotal = data.$2 ?? 0.0;
      //
      //     return ListView.separated(
      //       padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      //       itemCount: items.length + 1,
      //       separatorBuilder: (_, __) => const SizedBox(height: 12),
      //       itemBuilder: (context, index) {
      //         if (index == 0) {
      //           return _TotalBanner(
      //             type: type,
      //             total: grandTotal,
      //             cardCount: items.length,
      //             expenseCount: items.length,
      //           );
      //         }
      //         final card = items[index - 1];
      //         return _CardRow(
      //           summary: card,
      //           rank: index,
      //           share: grandTotal > 0 ? grandTotal / grandTotal : 0,
      //           color: type.color,
      //           onTap: null,
      //         );
      //       },
      //     );
      //   },
      // ),
    );
  }
}

class _TotalBanner extends StatelessWidget {
  final ExpenseType type;
  final double total;
  final int cardCount;
  final int expenseCount;

  const _TotalBanner({
    required this.type,
    required this.total,
    required this.cardCount,
    required this.expenseCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [type.color.withOpacity(.85), type.color.withOpacity(.4)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: type.color.withOpacity(.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(type.icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL ${type.label.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '₹${total.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$expenseCount ${expenseCount == 1 ? 'expense' : 'expenses'} '
                  'across $cardCount ${cardCount == 1 ? 'card' : 'cards'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardRow extends StatelessWidget {
  final CreditCardModel summary;
  final int rank;
  final double share; // 0..1
  final Color color;
  final VoidCallback? onTap;

  const _CardRow({
    required this.summary,
    required this.rank,
    required this.share,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (share * 100).clamp(0, 100).toStringAsFixed(0);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColor.creditGradientStart, AppColor.creditGradientEnd],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.creditBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColor.creditAccent.withOpacity(.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.credit_card_rounded,
                        color: AppColor.creditAccent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summary.cardName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColor.creditAccent,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            "0",
                            style: TextStyle(
                              color: AppColor.creditAccent.withOpacity(.55),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              '₹${0.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: AppColor.creditAccent,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$percent%',
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (onTap != null) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColor.creditAccent.withOpacity(.5),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: share.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: Colors.white.withOpacity(.08),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Message({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColor.creditAccent.withOpacity(.4)),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColor.creditAccent.withOpacity(.6),
                fontSize: 15,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.creditAccent,
                  foregroundColor: AppColor.creditDark,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
