import 'package:expence_app/core/services/session_maganger.dart';
import 'package:expence_app/features/creditCardManagement/domain/repository/credit_repo.dart';
import 'package:expence_app/features/expense/domain/repository/expense_repository.dart';
import 'package:expence_app/features/history/domain/repository/history_repo.dart';
import 'package:flutter/foundation.dart';

import '../../../../shared/models/month_stats.dart';
import '../../../../shared/models/year_stats.dart';
import '../../../expense/data/model/expense_model.dart';

class HistoryPageProvider extends ChangeNotifier {

  HistoryPageProvider({
    required HistoryRepository historyRepository,
    required ExpenseRepository expenseRepo,
    required CreditRepository creditRepo,
  })  : _historyRepository = historyRepository,
        _expenseRepository = expenseRepo,
        _creditRepository = creditRepo {
    final now = DateTime.now();
    _selectedYear = now.year.toString();
    _selectedMonth = now.month;
    _load(full: true);
  }

  final HistoryRepository _historyRepository;
  final ExpenseRepository _expenseRepository;
  // ignore: unused_field
  final CreditRepository _creditRepository;

  // Read at fetch time, so it always matches the logged-in user
  String get uid => SessionManager.instance.requireUid;

  late String _selectedYear;
  late int _selectedMonth;

  String get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;

  // ── Cached data ────────────────────────────────────────────────────
  YearStats? _yearStats;
  MonthStats? _monthStats;
  YearStats? _creditYearStats;
  MonthStats? _creditMonthStats;
  List<ExpenseDay> _yearExpenseDays = [];

  // Derived caches, cleared whenever the inputs change
  List<ExpenseDay>? _monthDaysCache;
  Map<String, List<ExpenseDay>>? _groupedCache;

  // ── Load state ─────────────────────────────────────────────────────
  bool _isLoading = false;
  bool _loadedOnce = false;
  String? _error;
  int _requestId = 0; // ignores responses from outdated requests
  bool _disposed = false;

  bool get isLoading => _isLoading;
  bool get hasData => _loadedOnce;
  String? get error => _error;

  YearStats? get yearStats => _yearStats;
  MonthStats? get monthStats => _monthStats;
  YearStats? get creditYearStats => _creditYearStats;
  MonthStats? get creditMonthStats => _creditMonthStats;

  // ── Derived values ─────────────────────────────────────────────────
  double get monthTotal => _monthStats?.grandTotal ?? 0.0;

  String get _selectedMonthId =>
      '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}';

  int get _daysInSelectedMonth =>
      DateTime(int.parse(_selectedYear), _selectedMonth + 1, 0).day;

  int get daysInSelectedMonth =>
      DateTime(int.parse(_selectedYear), _selectedMonth + 1, 0).day;

  /// Days with no spending (what `totalDays` used to return)
  int get noSpendDays => _daysInSelectedMonth - monthExpenseDays.length;

  /// Days to divide by: the full month, or only the days so far for the current one
  int get _daysCounted {
    final now = DateTime.now();
    final year = int.parse(_selectedYear);
    if (year == now.year && _selectedMonth == now.month) return now.day;
    if (year > now.year || (year == now.year && _selectedMonth > now.month)) {
      return 0; // future month
    }
    return _daysInSelectedMonth;
  }

  double get avgPerDay => _daysCounted > 0 ? monthTotal / _daysCounted : 0.0;

  double get highestDay {
    final days = monthExpenseDays;
    if (days.isEmpty) return 0.0;
    return days.map((d) => d.total).reduce((a, b) => a > b ? a : b);
  }

  List<ExpenseDay> get monthExpenseDays => _monthDaysCache ??= _yearExpenseDays
      .where((d) => d.dateId.startsWith(_selectedMonthId))
      .toList();

  Map<String, List<ExpenseDay>> getGroupedByMonth() =>
      _groupedCache ??= () {
        final map = <String, List<ExpenseDay>>{};
        for (final d in _yearExpenseDays) {
          map.putIfAbsent(d.dateId.substring(0, 7), () => []).add(d);
        }
        return map;
      }();

  double _creditPercent(double Function(MonthStats) pick) {
    final s = _creditMonthStats;
    if (s == null || s.grandTotal <= 0) return 0;
    return pick(s) / s.grandTotal * 100;
  }

  double get creditLuxuryPercent => _creditPercent((s) => s.luxury);
  double get creditNeededPercent => _creditPercent((s) => s.needed);

  // ── Selection ──────────────────────────────────────────────────────
  void setYear(String year) {
    if (_selectedYear == year) return;
    _selectedYear = year;
    _invalidateDerived();
    fetchHistoryData(); // the year changed, so reload everything
  }

  void setMonth(int month) {
    if (_selectedMonth == month) return;
    _selectedMonth = month;
    _invalidateDerived();
    _load(full: false); // only the month stats change
  }

  // ── Loading ────────────────────────────────────────────────────────
  /// Use when the screen opens: skips the fetch if data is already cached
  Future<void> loadIfNeeded() async {
    if (_loadedOnce || _isLoading) return;
    await fetchHistoryData();
  }

  /// Full reload. Old data stays visible while it runs, so it works as a silent refresh
  Future<void> fetchHistoryData() => _load(full: true);

  Future<void> refresh() => fetchHistoryData();

  Future<void> _load({required bool full}) async {
    final requestId = ++_requestId;
    final year = _selectedYear;
    final month = _selectedMonth;

    _isLoading = true;
    _error = null;
    _notify();

    try {
      final userId = uid;

      if (full) {
        final (monthStats, yearStats, creditYear, creditMonth, days) = await (
        _historyRepository.fetchMonthStats(
            uid: userId, selectedYear: year, selectedMonth: month),
        _historyRepository.fetchYearStats(uid: userId, selectedYear: year),
        _historyRepository.fetchCreditYearStats(
            uid: userId, selectedYear: year),
        _historyRepository.fetchCreditMonthStats(
            uid: userId, selectedYear: year, selectedMonth: month),
        _expenseRepository.fetchYearExpenseDays(
            uid: userId, selectedYear: year),
        ).wait;

        if (requestId != _requestId) return; // a newer request replaced this one

        _monthStats = monthStats;
        _yearStats = yearStats;
        _creditYearStats = creditYear;
        _creditMonthStats = creditMonth;
        _yearExpenseDays = days ?? [];
      } else {
        final (monthStats, creditMonth) = await (
        _historyRepository.fetchMonthStats(
            uid: userId, selectedYear: year, selectedMonth: month),
        _historyRepository.fetchCreditMonthStats(
            uid: userId, selectedYear: year, selectedMonth: month),
        ).wait;

        if (requestId != _requestId) return;

        _monthStats = monthStats;
        _creditMonthStats = creditMonth;
      }

      _invalidateDerived();
      _loadedOnce = true;
    } catch (e, st) {
      if (requestId != _requestId) return;
      _error = e.toString();
      debugPrint('❌ Error fetching history data: $e');
      debugPrintStack(stackTrace: st);
    } finally {
      if (requestId == _requestId) {
        _isLoading = false;
        _notify();
      }
    }
  }

  void _invalidateDerived() {
    _monthDaysCache = null;
    _groupedCache = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}