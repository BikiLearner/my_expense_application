
import '../../data/models/income_model.dart';
abstract class IncomeRepository {
  Future<List<IncomeModel>> getIncomes();

  Future<void> addIncome(IncomeModel income);

  Future<void> updateIncome(IncomeModel income);

  Future<void> deleteIncome(String id);
}
