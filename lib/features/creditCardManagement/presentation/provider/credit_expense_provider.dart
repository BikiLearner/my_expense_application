import 'dart:async';

import 'package:expence_app/features/creditCardManagement/data/model/billing_cycle_model.dart';
import 'package:expence_app/features/creditCardManagement/data/model/credit_card_expense_item_model.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/services/session_maganger.dart';
import '../../../../shared/dialogs/app_loader_dialog.dart';
import '../../../../shared/enums/expense_type.dart';
import '../../data/model/credit_card.dart';
import '../../domain/repository/credit_repo.dart';
import 'credit_card_and_billing_provider.dart';

class CreditExpenseProvider extends ChangeNotifier {

  CreditExpenseProvider({required CreditRepository repository})
      : _repository = repository;

  int _expenseListenRequestId = 0;
  final Map<String, List<CreditExpenseItem>> _expensesByBillingCycle = {};




  BillingCycleModel? _selectedBillingCycleModel;

  BillingCycleModel? get selectedBillingCycleModel =>
      _selectedBillingCycleModel;


  CreditCardAndBillingProvider? _billingProvider;

  CreditCardModel? get selectedCreditCard =>
      _billingProvider?.selectedCreditCard;


  DateTime get minimumSelectableDate =>
      _selectedBillingCycleModel?.startDate ?? DateTime.now();

  DateTime get maximumSelectableDate =>
      _selectedBillingCycleModel?.endDate ?? DateTime.now();

  bool isDateInCurrentBillingCycle(DateTime date) {
    final cycle = _selectedBillingCycleModel;
    if (cycle == null) return false;

    final day = DateTime(date.year, date.month, date.day);

    return !day.isBefore(cycle.startDate) && !day.isAfter(cycle.endDate);
  }

  String _title = "";

  String get title => _title;
  final TextEditingController amountController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  int _titleResetId = 0;

  int get titleResetId => _titleResetId;
  int _split = 0;

  int get split => _split;

  void setSplit(int value) {
    _split = value;
    notifyListeners();
  }

  bool _toggleUtilisationBox = false;

  bool get toggleUtilisationBox => _toggleUtilisationBox;

  void setToggleUtilisationBox() {
    _toggleUtilisationBox = !_toggleUtilisationBox;
    notifyListeners();
  }

  //selected type
  ExpenseType _selectedType = ExpenseType.luxury;

  ExpenseType get selectedType => _selectedType;

  DateTime _selectedDate = DateTime.now();

  DateTime get selectedDate => _selectedDate;

  List<CreditExpenseItem> _cachedExpenses = [];

  List<CreditExpenseItem> get cachedExpenses => _cachedExpenses;

  final CreditRepository _repository;

  StreamSubscription<List<CreditExpenseItem>>? _expenseSubscription;

  bool _isLoading = false;

  bool get isLoading => _isLoading;

  double get totalExpense {
    return _cachedExpenses.fold(0.0, (sum, expense) => sum + expense.amount);
  }



  void setLoading(bool value) {
    if (_isLoading == value) return;
    _isLoading = value;
    notifyListeners();
  }

  void setSelectedDate(DateTime date) {
    if (_selectedDate != date) {
      _selectedDate = date;
      _cachedExpenses = [];
      _listenToExpenses();
      notifyListeners();
    }
  }

  void setTitle(String value) {
    _title = value;
    notifyListeners();
  }

  void setSelectedBillingCycle(BillingCycleModel cycle) {
    if (_selectedBillingCycleModel?.billingCycleId ==
        cycle.billingCycleId) {
      return;
    }

    _selectedBillingCycleModel = cycle;
    _cachedExpenses = [];

    _listenToExpenses();
    notifyListeners();
  }


  List<CreditExpenseItem> getBillingCycleItemsById(String creditCardId, String billingCycleId) {
    final key = '${creditCardId}_$billingCycleId';
    return _expensesByBillingCycle[key] ?? [];
  }

  void updateBillingProvider(
      CreditCardAndBillingProvider billingProvider,
      ) {
    final previousCardId = _billingProvider?.selectedCreditCard?.creditCardId;
    final previousCycleId = _selectedBillingCycleModel?.billingCycleId;

    _billingProvider = billingProvider;

    final card = billingProvider.selectedCreditCard;

    final cycles = card == null
        ? <BillingCycleModel>[]
        : billingProvider.cyclesFor(card.creditCardId);

    final latestCycle = card == null
        ? null
        : billingProvider.currentCycleForCard(card.creditCardId);

    final selectedCycle = cycles.where(
          (cycle) => cycle.billingCycleId == previousCycleId,
    );

    if (previousCardId == card?.creditCardId &&
        selectedCycle.isNotEmpty) {
      _selectedBillingCycleModel = selectedCycle.first;
    } else {
      _selectedBillingCycleModel = latestCycle;
    }

    final newCardId = card?.creditCardId;
    final newCycleId = _selectedBillingCycleModel?.billingCycleId;

    if (previousCardId != newCardId ||
        previousCycleId != newCycleId) {
      _cachedExpenses = [];
      _listenToExpenses();
    }

    notifyListeners();
  }

  Future<void> addCreditExpense(BuildContext context) async {
    debugPrint("Started expense process");
    AppLoader.show(context, message: 'Saving expense...');

    final user = SessionManager.instance.user;
    if (user == null) {
      AppLoader.hide();
      return;
    }

    debugPrint("Started expense process 2");
    final title = _title.trim();
    final amount = double.tryParse(
      amountController.text.replaceAll(',', '').trim(),
    );
    debugPrint("Started expense process 3");
    final desc = descriptionController.text.trim();

    if (title.isEmpty || amount == null || amount <= 0) {
      AppLoader.hide();
      return;
    }
    debugPrint("Started expense process 4");
    final card = selectedCreditCard;

    if (card == null) {
      throw Exception('Please select a credit card.');
    }
    debugPrint("Started expense process 5");

    try {
      await _repository.addCreditExpense(
        card: card,
        title: title,
        amount: amount,
        description: desc,
        expenseTypeName: _selectedType.name,
        split: _split,
        purchaseDate: DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
          DateTime.now().hour,
          DateTime.now().minute,
          DateTime.now().second,
        ),
      );

      clearForm();

      if (kDebugMode) {
        print("⚡ Expense added instantly for ");
      }
    } catch (e) {
      debugPrint("❌ Add expense failed: $e");
    } finally {
      AppLoader.hide();
    }
  }

  Future<List<CreditExpenseItem>> fetchCreditExpenseByBillingId(
      String billingCycleId,
      String creditCardId,
      ) async {
    final key = '${creditCardId}_$billingCycleId';

    if (_expensesByBillingCycle.containsKey(key) &&
        creditCardId != selectedCreditCard?.creditCardId &&
        billingCycleId != _selectedBillingCycleModel?.billingCycleId) {
      return _expensesByBillingCycle[key]!;
    }

    // Fetch from repository.
    final expenses = await _repository.fetchCreditExpensesByBillingCycleId(
      creditCardId: creditCardId,
      billingCycleId: billingCycleId,
    );

    // Save in cache.
    _expensesByBillingCycle[key] = expenses;

    notifyListeners();
    return expenses;
  }

  void resetTitleField() {
    _title = '';
    _titleResetId++;
    notifyListeners();
  }

  void clearForm() {
    _title = "";
    amountController.clear();
    descriptionController.clear();
    _split = 0;
    _selectedType = ExpenseType.luxury; // Reset to default
    resetTitleField();
    notifyListeners();
  }




  /// Fetch cards, give any card without a current cycle one, then fetch again.




  Future<void> _listenToExpenses() async {
    final requestId = ++_expenseListenRequestId;
    await _expenseSubscription?.cancel();

    debugPrint("Called listen to expense");

    final card = selectedCreditCard;
    final billingCycle = _selectedBillingCycleModel;

    if (card == null || billingCycle == null) {
      if (requestId != _expenseListenRequestId) return;
      _cachedExpenses = [];
      notifyListeners();
      return;
    }

    _expenseSubscription = _repository
        .watchCreditExpensesByDate(
          creditCardId: card.creditCardId,
          billingCycleId: billingCycle.billingCycleId,
          selectedDate: selectedDate,
        )
        .listen(
          (expenses) {
            if (requestId != _expenseListenRequestId) return;
            _cachedExpenses = expenses;
            final key = '${card.creditCardId}_${billingCycle.billingCycleId}';
            _expensesByBillingCycle[key] = expenses;
            notifyListeners();
          },
          onError: (e, stackTrace) {
            if (requestId != _expenseListenRequestId) return;
            debugPrint('❌ Failed to listen credit expenses: $e');
            debugPrintStack(stackTrace: stackTrace);
          },
        );
  }


  Future<void> editExpense({
    required BuildContext context,
    required String docId,
  }) async {
    AppLoader.show(context, message: 'Updating expense...');

    try {
      final title = _title.trim();
      final amount = double.tryParse(
        amountController.text.replaceAll(',', '').trim(),
      );
      final description = descriptionController.text.trim();

      if (title.isEmpty || amount == null || amount <= 0) {
        throw Exception('Invalid expense details.');
      }
      final card = selectedCreditCard;

      if (card == null) {
        throw Exception('Please select a credit card.');
      }

      if (_selectedBillingCycleModel == null) {
        throw Exception('No billing cycle selected.');
      }

      await _repository.editCreditExpense(
        creditCardId: card.creditCardId,
        billingCycleId: _selectedBillingCycleModel!.billingCycleId,
        expenseId: docId,
        title: title,
        amount: amount,
        description: description,
        split: _split,
        expenseTypeName: _selectedType.name,
        purchaseDate: DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
          DateTime.now().hour,
          DateTime.now().minute,
          DateTime.now().second,
        ),
      );

      clearForm();
    } catch (e, stackTrace) {
      debugPrint('❌ Edit expense failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      AppLoader.hide();
    }
  }

  Future<void> deleteExpense({
    required BuildContext context,
    required String expenseId,
    String creditCardId = '',
    String billingCycleId = '',
  }) async {
    AppLoader.show(context, message: 'Deleting expense...');
    final card = selectedCreditCard;

    try {
      if (card == null) {
        throw Exception('Please select a credit card.');
      }

      if (_selectedBillingCycleModel == null) {
        throw Exception('No billing cycle selected.');
      }

      final targetCardId = creditCardId.isNotEmpty
          ? creditCardId
          : card.creditCardId;
      final targetCycleId = billingCycleId.isNotEmpty
          ? billingCycleId
          : _selectedBillingCycleModel?.billingCycleId;

      if (targetCycleId == null) {
        throw Exception('Missing credit card or billing cycle information.');
      }

      await _repository.deleteCreditExpense(
        creditCardId: targetCardId,
        billingCycleId: targetCycleId,
        expenseId: expenseId,
      );

      if (kDebugMode) {
        print('🗑️ Credit expense deleted successfully');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Delete expense failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      AppLoader.hide();
    }
  }

  void setExpenseType(ExpenseType type) {
    if (_selectedType == type) return;
    _selectedType = type;
    notifyListeners();
  }

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    _expenseSubscription?.cancel();
    super.dispose();
  }
}
