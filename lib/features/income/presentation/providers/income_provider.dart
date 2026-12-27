import 'package:expence_app/shared/dialogs/app_loader_dialog.dart';
import 'package:flutter/material.dart';

import '../../data/models/income_model.dart';
import '../../domain/repositories/income_repository.dart';

class IncomeProvider extends ChangeNotifier {
  IncomeProvider({required IncomeRepository repository})
      : _repository = repository {
    fetchIncomes();
  }

  final IncomeRepository _repository;

  List<IncomeModel> _incomes = const [];
  double _totalIncome = 0;
  bool _isLoading = false;

  List<IncomeModel> get incomes => _incomes;
  bool get isLoading => _isLoading;
  double get totalIncome => _totalIncome;
  int get totalIncomeRecords => _incomes.length;

  double get getThisMonthIncome {
    final now = DateTime.now();
    return getIncomeByMonth(year: now.year, month: now.month);
  }

  /// Always assigns a NEW list so Selector can detect the change.
  void _setIncomes(Iterable<IncomeModel> items) {
    _incomes = List.unmodifiable(
      items.toList()..sort((a, b) => b.dateAdded.compareTo(a.dateAdded)),
    );
    _totalIncome = _incomes.fold(0.0, (sum, i) => sum + i.amount);
  }

  Future<void> fetchIncomes() async {
    _isLoading = true;
    notifyListeners();
    try {
      _setIncomes(await _repository.getIncomes());
    } catch (e, s) {
      debugPrint('❌ Failed to fetch incomes: $e');
      debugPrintStack(stackTrace: s);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addIncome({
    required BuildContext context,
    required String source,
    required String description,
    required double amount,
    required DateTime earnedDate,
  }) {
    return _run(context, 'Adding income...', 'add', () async {
      await _repository.addIncome(
        IncomeModel(
          id: '',
          dateAdded: DateTime.now(),
          earnedDate: earnedDate,
          source: source.trim(),
          description: description.trim(),
          amount: amount,
        ),
      );
      await fetchIncomes();
    });
  }

  Future<bool> updateIncome({
    required BuildContext context,
    required IncomeModel income,
  }) {
    return _run(context, 'Updating income...', 'update', () async {
      await _repository.updateIncome(income);
      await fetchIncomes();
    });
  }

  Future<bool> deleteIncome({
    required BuildContext context,
    required String incomeId,
  }) {
    return _run(context, 'Deleting income...', 'delete', () async {
      await _repository.deleteIncome(incomeId);
      _setIncomes(_incomes.where((i) => i.id != incomeId));
      notifyListeners();
    });
  }

  /// Shared loader and error handling. Returns true on success.
  Future<bool> _run(
      BuildContext context,
      String message,
      String action,
      Future<void> Function() task,
      ) async {
    AppLoader.show(context, message: message);
    try {
      await task();
      return true;
    } catch (e, s) {
      debugPrint('❌ Failed to $action income: $e');
      debugPrintStack(stackTrace: s);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to $action income: $e')),
        );
      }
      return false;
    } finally {
      AppLoader.hide();
    }
  }

  List<IncomeModel> getIncomesByMonth({required int year, required int month}) {
    return _incomes
        .where((i) => i.dateAdded.year == year && i.dateAdded.month == month)
        .toList();
  }

  double getIncomeByMonth({required int year, required int month}) {
    return getIncomesByMonth(year: year, month: month)
        .fold(0.0, (sum, i) => sum + i.amount);
  }
}