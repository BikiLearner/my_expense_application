import 'package:expence_app/features/history/presentation/widgets/grandTotalWidgets/grand_total_banner.dart';
import 'package:expence_app/features/history/presentation/widgets/historyScreenWidgets/quick_stat_card_gt.dart';
import 'package:flutter/material.dart';

import '../../../../../core/services/audio_player.dart';
import '../grandTotalWidgets/grand_total_credit_card_one.dart';
import '../month_list_page.dart';
import 'month_navigation_tile.dart';

class NormalExpenseHistoryWidget extends StatelessWidget {
  const NormalExpenseHistoryWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          /// 🔥 GRAND TOTAL BANNER
          GrandTotalBanner(),

          QuickStatsRow(avg: 23, isCredit: false, highest: 44),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: MonthNavigationTile(
              isCredit: false,
              onTap: () async {
                final audioService = AudioPlayerService();
                await audioService.play('audio/fahhhhh.mp3', isAsset: true);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MonthlyExpensePageHolidingList(),
                  ),
                );
              },
            ),
          ),

          /// 📊 QUICK STATS
        ],
      ),
    );
  }
}
