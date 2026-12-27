

import '../../domain/repositories/income_repository.dart';
import '../datasources/income_datasource.dart';
import '../models/income_model.dart';

class IncomeRepositoryImpl implements IncomeRepository {
  IncomeRepositoryImpl({IncomeDatasource? datasource})
      : _datasource = datasource ?? IncomeDatasource();

  final IncomeDatasource _datasource;

  @override
  Future<List<IncomeModel>> getIncomes() {
    return _datasource.fetchIncomes();
  }

  @override
  Future<void> addIncome(IncomeModel income) {
    return _datasource.addIncome(
      source: income.source,
      description: income.description,
      amount: income.amount, earnedDate: income.earnedDate,
    );
  }

  @override
  Future<void> updateIncome(IncomeModel income) {
    return _datasource.updateIncome(
      incomeId: income.id,
      source: income.source,
      description: income.description,
      amount: income.amount, earnedDate: income.earnedDate,
    );
  }

  @override
  Future<void> deleteIncome(String id) {
    return _datasource.deleteIncome(incomeId: id);
  }
}
