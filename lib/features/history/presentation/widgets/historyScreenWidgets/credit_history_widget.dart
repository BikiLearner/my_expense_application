import 'package:expence_app/features/history/presentation/widgets/historyScreenWidgets/quick_stat_card_gt.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/routes/app_routes.dart';
import '../grandTotalWidgets/grand_total_credit_card_one.dart';
import '../month_list_page.dart';
import 'month_navigation_tile.dart';

class CreditHistoryWidget extends StatelessWidget {
  const CreditHistoryWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          /// 🔥 GRAND TOTAL BANNER
          GrandTotalCreditCardOne(),

          QuickStatsRow(avg: 23, isCredit: true, highest: 44),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: MonthNavigationTile(
              isCredit: true,
              onTap: () async {
                context.push(AppRoutes.creditCards);

              },
            ),
          ),

          /// 📊 QUICK STATS
        ],
      ),
    );
  }
}
