import 'package:expence_app/features/expense/data/model/expense_items.dart';
import 'package:flutter/cupertino.dart';

import '../../data/model/billing_cycle_model.dart';
import '../../data/model/credit_card.dart';
import '../../data/model/credit_card_expense_item_model.dart';
import 'credit_card_and_billing_provider.dart';
import 'credit_expense_provider.dart';

class CreditCardDetailsProvider extends ChangeNotifier {
  final CreditCardModel? _selectedCard;

  CreditCardDetailsProvider({
    required CreditCardModel creditCard,
  }) : _selectedCard = creditCard;

  CreditCardAndBillingProvider? _billingProvider;
  CreditExpenseProvider? _expenseProvider;

  final List<CreditExpenseItem> _expenseList = [];

  String? _loadedBillingCycleId;

  List<CreditExpenseItem> expenseListForCycle(
      String billingCycleId, {
        bool forceRefresh = false,
      }) {
    final isDifferentCycle = _loadedBillingCycleId != billingCycleId;

    if (forceRefresh || isDifferentCycle || (_expenseList.isEmpty && !_fetchingExpenses)) {
      _loadedBillingCycleId = billingCycleId;
      Future.microtask(() => getBillingCycleItemsById(billingCycleId));
    }

    return List.unmodifiable(_expenseList);
  }


  bool _fetchingExpenses = false;
  bool get fetchingExpenses => _fetchingExpenses;

  void updateSources({
    required CreditCardAndBillingProvider billingProvider,
    required CreditExpenseProvider expenseProvider,
  }) {

    final changed =
        _billingProvider != billingProvider || _expenseProvider != expenseProvider;
    _billingProvider = billingProvider;
    _expenseProvider = expenseProvider;

    if (changed && hasListeners) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (hasListeners) {
          notifyListeners();
        }
      });
    }
  }

  // Selected card comes from the central provider.
  CreditCardModel? get selectedCard => _selectedCard;

  // Billing cycles come from the central provider.
  List<BillingCycleModel> get billingCycles {
    final card = selectedCard;

    if (card == null || _billingProvider == null) {
      return [];
    }

    return _billingProvider!.cyclesFor(card.creditCardId);
  }

  String? _activeBillingCycleId;
  String? _expenseError;
  String? get expenseError => _expenseError;

  Future<void> getBillingCycleItemsById(String billingCycleId) async {
    final cardId = selectedCard?.creditCardId;
    if (cardId == null) {
      _expenseList.clear();
      _fetchingExpenses = false;
      _expenseError = null;
      notifyListeners();
      return;
    }

    _activeBillingCycleId = billingCycleId;
    _fetchingExpenses = true;
    _expenseError = null;
    notifyListeners();

    try {
      final expenseList =
          await _expenseProvider?.fetchCreditExpenseByBillingId(
            billingCycleId,
            cardId,
          ) ??
              [];

      // Ignore stale response if the user switched to another cycle mid-fetch
      if (_activeBillingCycleId != billingCycleId) return;

      _expenseList
        ..clear()
        ..addAll(expenseList);
    } catch (e) {
      if (_activeBillingCycleId != billingCycleId) return;
      _expenseError = e.toString();
    } finally {
      if (_activeBillingCycleId == billingCycleId) {
        _fetchingExpenses = false;
        if (hasListeners) notifyListeners();
      }
    }
  }

  // Expenses are read from the expense provider.
  // Adapt this call to your actual expense-provider API.
  // List<CreditExpenseItem> get selectedCycleExpenses {
  //   final card = selectedCard;
  //   final cycleId = _selectedBillingCycleId;
  //
  //   if (card == null ||
  //       cycleId == null ||
  //       _expenseProvider == null) {
  //     return [];
  //   }
  //
  //   return _expenseProvider!
  //       .getExpensesByCardAndCycle(card.id, cycleId);
  // }
}