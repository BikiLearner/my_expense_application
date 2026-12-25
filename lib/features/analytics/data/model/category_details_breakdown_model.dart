
import 'package:expence_app/shared/enums/expense_type.dart';

import '../../../expense/data/model/expense_items.dart';
import '../../../creditCardManagement/data/model/credit_card_expense_item_model.dart';

enum CategoryExpenseSource {
  normal,
  creditCard,
}

class CategoryDetailsBreakdownModel {
  // ==================================================
  // CATEGORY INFORMATION
  // ==================================================

  final String categoryName;

  // ==================================================
  // INDIVIDUAL EXPENSE INFORMATION
  // These fields are populated for expense entries.
  // ==================================================

  final String? id;
  final String? description;
  final double amount;
  final ExpenseType? type;
  final DateTime? date;
  final CategoryExpenseSource? source;

  // Keep the actual original model object.
  // Can be ExpenseItem or CreditExpenseItem.
  final Object? originalItem;

  // Category contains its individual expense entries.
  // Entries use this same model.
  final List<CategoryDetailsBreakdownModel> items;

  const CategoryDetailsBreakdownModel({
    required this.categoryName,
    this.id,
    this.description,
    this.amount = 0,
    this.type,
    this.date,
    this.source,
    this.originalItem,
    this.items = const [],
  });

  // ==================================================
  // CATEGORY CALCULATIONS
  // ==================================================

  double get total =>
      items.fold(0.0, (sum, item) => sum + item.amount);

  double get needed => _getTypeTotal(ExpenseType.needed);

  double get luxury => _getTypeTotal(ExpenseType.luxury);

  double get saving => _getTypeTotal(ExpenseType.saving);

  double _getTypeTotal(ExpenseType expenseType) {
    return items
        .where((item) => item.type == expenseType)
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  // ==================================================
  // PERCENTAGES
  // ==================================================

  double get neededPercentage => _percentage(needed);

  double get luxuryPercentage => _percentage(luxury);

  double get savingPercentage => _percentage(saving);

  double _percentage(double value) {
    return total == 0 ? 0 : value / total;
  }

  // ==================================================
  // PAYMENT SOURCE BREAKDOWN
  // ==================================================

  double get normalTotal =>
      _getSourceTotal(CategoryExpenseSource.normal);

  double get creditCardTotal =>
      _getSourceTotal(CategoryExpenseSource.creditCard);

  double _getSourceTotal(CategoryExpenseSource expenseSource) {
    return items
        .where((item) => item.source == expenseSource)
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  // ==================================================
  // INDIVIDUAL EXPENSE LISTS
  // ==================================================

  List<CategoryDetailsBreakdownModel> get normalItems =>
      items.where(
            (item) => item.source == CategoryExpenseSource.normal,
      ).toList();

  List<CategoryDetailsBreakdownModel> get creditCardItems =>
      items.where(
            (item) => item.source == CategoryExpenseSource.creditCard,
      ).toList();

  // ==================================================
  // SINGLE CALCULATOR
  // Accepts normal and credit card expenses.
  // Returns all category breakdowns.
  // ==================================================

  static List<CategoryDetailsBreakdownModel> calculate({
    required List<String> registeredCategories,
    List<ExpenseItem> normalExpenses = const [],
    List<CreditExpenseItem> creditCardExpenses = const [],
  }) {
    // Normalize registered categories.
    final registered = {
      for (final category in registeredCategories)
        category.trim().toLowerCase(): category.trim(),
    };

    // Temporary grouping.
    final Map<String, List<CategoryDetailsBreakdownModel>> grouped = {};

    void addExpense({
      required String category,
      required String id,
      required String description,
      required double amount,
      required ExpenseType type,
      required DateTime date,
      required CategoryExpenseSource source,
      required Object originalItem,
    }) {
      final normalized = category.trim().toLowerCase();

      final categoryName = registered[normalized] ?? 'Others';

      final key = categoryName.toLowerCase();

      grouped.putIfAbsent(key, () => []);

      grouped[key]!.add(
        CategoryDetailsBreakdownModel(
          categoryName: categoryName,
          id: id,
          description: description,
          amount: amount,
          type: type,
          date: date,
          source: source,
          originalItem: originalItem,
        ),
      );
    }

    // Normal expenses.
    for (final expense in normalExpenses) {
      addExpense(
        category: expense.title,
        id: expense.id,
        description: expense.description,
        amount: expense.amount,
        type: expense.type,
        date: expense.createdAt,
        source: CategoryExpenseSource.normal,
        originalItem: expense,
      );
    }

    // Credit card expenses.
    for (final expense in creditCardExpenses) {
      addExpense(
        category: expense.title,
        id: expense.id,
        description: expense.description,
        amount: expense.personalAmount,
        type: expense.type,
        date: expense.purchaseDate,
        source: CategoryExpenseSource.creditCard,
        originalItem: expense,
      );
    }

    // Build final category models.
    final result = grouped.entries.map((entry) {
      final categoryName = entry.value.first.categoryName;

      final categoryItems = List<CategoryDetailsBreakdownModel>.of(
        entry.value,
      )..sort((a, b) => b.date!.compareTo(a.date!));

      return CategoryDetailsBreakdownModel(
        categoryName: categoryName,
        items: categoryItems,
      );
    }).toList();

    // Sort categories by spending.
    result.sort((a, b) => b.total.compareTo(a.total));

    return result;
  }

  // ==================================================
  // GLOBAL CALCULATIONS
  // ==================================================

  static double getOverallTotal(
      List<CategoryDetailsBreakdownModel> categories,
      ) {
    return categories.fold(
      0.0,
          (sum, category) => sum + category.total,
    );
  }

  // ==================================================
  // AMOUNT FORMATTER
  // ==================================================

  static String formatAmount(double value) {
    if (value >= 100000) {
      return '${(value / 100000).toStringAsFixed(1)}L';
    }

    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }

    return value.toStringAsFixed(0);
  }
}
