import 'dart:async';

import 'package:expence_app/shared/backend_parts/datasources/app_preferences.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/shared_preference_constants.dart';
import '../../data/model/billing_cycle_model.dart';
import '../../data/model/credit_card.dart';
import '../../data/model/credit_overview.dart';
import '../../domain/repository/credit_repo.dart';

class CreditCardAndBillingProvider extends ChangeNotifier {
  CreditCardAndBillingProvider({
    required CreditRepository creditRepo,
    this.cycleLimit = 6,
  }) : _repo = creditRepo {
    _subscribe();
  }

  final CreditRepository _repo;
  final int cycleLimit;

  StreamSubscription<CreditOverview>? _sub;
  CreditOverview _overview = CreditOverview.empty;
  String? _selectedCardId;

  bool _hasData = false;
  bool _isRefreshing = false;
  String? _error;
  bool _disposed = false;

  Completer<void>? _refreshCompleter;

  // ── State ──────────────────────────────────────────────────────────
  /// True only until the first load. Later refreshes keep old data visible
  bool get isLoading => !_hasData && _error == null;
  bool get isRefreshing => _isRefreshing;
  bool get hasData => _hasData;
  String? get error => _error;

  List<CreditCardModel> get creditCards => _overview.cards;

  CreditCardModel? get selectedCreditCard => _overview.cards
      .where((c) => c.creditCardId == _selectedCardId)
      .firstOrNull;

  BillingCycleModel? get selectedBillingCycleModel => _selectedCardId == null
      ? null
      : _overview.currentCycleFor(_selectedCardId!);

  BillingCycleModel? currentCycleForCard(String cardId) =>
      _overview.currentCycleFor(cardId);

  /// Current + past cycles loaded for this card, newest first
  List<BillingCycleModel> cyclesFor(String cardId) =>
      _overview.cyclesFor(cardId);

  BillingCycleModel? cycleById(String cardId, String billingCycleId) {
    for (final cycle in cyclesFor(cardId)) {
      if (cycle.billingCycleId == billingCycleId) {
        return cycle;
      }
    }
    return null;
  }

  bool hasMoreCycles(String cardId) => _overview.hasMoreCycles(cardId);

  Future<void> selectCard(CreditCardModel card) async {
    try {
      await AppPreferences.instance.save<String>(
        SharedPreferenceConstants.previouslySelectedCreditCard,
        card.creditCardId,
      );

      _selectedCardId = card.creditCardId;
      _notify();
    } catch (e, stackTrace) {
      debugPrint('Error selecting credit card: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ── Derived totals ─────────────────────────────────────────────────
  double get totalCreditLimit =>
      creditCards.fold(0.0, (s, c) => s + c.creditLimit);

  double get totalOutstanding =>
      _overview.currentCycles.values.fold(0.0, (s, c) => s + c.totalAmount);

  double get totalAvailableCredit => totalCreditLimit - totalOutstanding;


  int get cardsUsedCount {
    return creditCards.where((card) {
      final currentCycle = currentCycleForCard(card.creditCardId);
      return (currentCycle?.totalAmount ?? 0) > 0;
    }).length;
  }
  // ── Refresh ────────────────────────────────────────────────────────
  /// Fetches everything again and restarts the live listeners.
  /// The old data stays on screen until the new data arrives.
  Future<void> refresh() {
    return _restart();
  }

  Future<void> _restart() {
    final completer = _refreshCompleter ??= Completer<void>();
    _sub?.cancel(); // the datasource stops its listeners and ignores in-flight fetches
    _isRefreshing = true;
    _notify();
    _subscribe();
    return completer.future;
  }

  void _finishRefresh() {
    _isRefreshing = false;
    final c = _refreshCompleter;
    _refreshCompleter = null;
    if (c != null && !c.isCompleted) c.complete();
  }

  void _subscribe() {
    _sub = _repo.watchCreditOverview(cycleLimit: cycleLimit).listen(
      _onOverview,
      onError: (Object e, StackTrace st) {
        debugPrint('❌ Credit overview failed: $e');
        debugPrintStack(stackTrace: st);
        // On a refresh failure the old data stays visible
        if (!_hasData) _error = 'Could not load credit cards';
        _finishRefresh();
        _notify();
      },
    );
  }

  // ── Stream handler ─────────────────────────────────────────────────
  Future<void> _onOverview(CreditOverview next) async {
    _overview = next;
    _hasData = true;
    _error = null;

    if (selectedCreditCard == null) {
      try {
        final savedCardId = AppPreferences.instance
            .get<String>(SharedPreferenceConstants.previouslySelectedCreditCard);

        final cardExists = next.cards.any(
              (card) => card.creditCardId == savedCardId,
        );

        _selectedCardId = cardExists
            ? savedCardId
            : next.cards.firstOrNull?.creditCardId;

        if (!cardExists && _selectedCardId != null) {
          await AppPreferences.instance.save<String>(
            SharedPreferenceConstants.previouslySelectedCreditCard,
            _selectedCardId!,
          );
        }
      } catch (e, stackTrace) {
        debugPrint('Error restoring selected card: $e');
        debugPrintStack(stackTrace: stackTrace);

        _selectedCardId = next.cards.firstOrNull?.creditCardId;
      }
    }

    _finishRefresh();
    _notify();
  }

  // ── Writes: refresh afterwards, since cards aren't live ────────────
  Future<void> addCreditCard({
    required String cardName,
    required String bankName,
    required double creditLimit,
    required int statementDay,
    required int dueDay,
  }) async {
    await _repo.createCreditCard(
      cardName: cardName,
      bankName: bankName,
      creditLimit: creditLimit,
      statementDay: statementDay,
      dueDay: dueDay,
    );
    await _restart(); // the new card has no cycle yet, so reconcile follows
  }

  Future<void> editCreditCard({
    required CreditCardModel oldCard,
    required String cardName,
    required String bankName,
    required double creditLimit,
    required int statementDay,
    required int dueDay,
  }) async {
    await _repo.updateCreditCard(
      creditCardId: oldCard.creditCardId,
      cardName: cardName,
      bankName: bankName,
      creditLimit: creditLimit,
      statementDay: statementDay,
      dueDay: dueDay,
    );
    await _restart(); // a changed statement day is detected against the old list
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _refreshCompleter = null;
    super.dispose();
  }
}