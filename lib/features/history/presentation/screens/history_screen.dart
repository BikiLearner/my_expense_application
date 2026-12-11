import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../shared/providers/home_navigation_provider.dart';
import '../../../../shared/widgets/linked_flip_card.dart';
import '../provider/history_page_provider.dart';
import '../widgets/historyScreenWidgets/credit_history_widget.dart';
import '../widgets/historyScreenWidgets/normal_expense_history_widget.dart';
import '../widgets/history_app_bar.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final showCredit = context.select<HomeNavigationProvider, bool>(
      (p) => p.showCredit,
    );

    return Scaffold(
      backgroundColor: AppColor.creditSurface, // or your app background
      appBar: const HistoryAppBar(),
      body: Selector<HistoryPageProvider, ({bool loading, String? error})>(
        // Only the *initial* load or a load with no data blocks the screen
        selector: (_, h) => (
          loading: h.isLoading && !h.hasData,
          error: h.hasData ? null : h.error,
        ),
        // Built once here, so history updates don't rebuild the flip card itself
        child: LinkedFlipCard(
          showBack: showCredit,
          front: const NormalExpenseHistoryWidget(),
          back: const CreditHistoryWidget(),
        ),
        builder: (context, state, content) {
          if (state.loading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColor.creditAccent),
            );
          }
          if (state.error != null) {
            return _ErrorView(
              onRetry: context.read<HistoryPageProvider>().fetchHistoryData,
            );
          }
          return content!;
        },
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            const Text(
              "Couldn't load your history",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Check your connection and try again.',
              style: TextStyle(
                color: Colors.white.withOpacity(.6),
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.creditAccent,
                foregroundColor: AppColor.creditDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
