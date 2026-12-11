// data/model/credit_overview.dart
import 'billing_cycle_model.dart';
import 'credit_card.dart';

class CreditOverview {
  const CreditOverview({
    required this.cards,
    required this.currentCycles,
    required this.cycleHistory,
    required this.cycleLimit,
  });

  final List<CreditCardModel> cards;

  /// cardId -> current cycle (live)
  final Map<String, BillingCycleModel> currentCycles;

  /// cardId -> newest cycles, newest first, at most [cycleLimit] (fetched once)
  final Map<String, List<BillingCycleModel>> cycleHistory;

  final int cycleLimit;

  static const empty = CreditOverview(
    cards: [],
    currentCycles: {},
    cycleHistory: {},
    cycleLimit: 0,
  );

  BillingCycleModel? currentCycleFor(String cardId) => currentCycles[cardId];

  /// All loaded cycles for a card. The live current cycle replaces its
  /// (possibly outdated) copy in the history, so totals always match.
  List<BillingCycleModel> cyclesFor(String cardId) {
    final history = cycleHistory[cardId] ?? const <BillingCycleModel>[];
    final live = currentCycles[cardId];
    if (live == null) return history;

    final merged = [...history];
    final i = merged.indexWhere((c) => c.billingCycleId == live.billingCycleId);
    if (i >= 0) {
      merged[i] = live;
    } else {
      merged.insert(0, live);
    }
    return merged;
  }

  /// True when the limit was hit, so older cycles may exist
  bool hasMoreCycles(String cardId) =>
      cycleLimit > 0 && (cycleHistory[cardId]?.length ?? 0) >= cycleLimit;
}