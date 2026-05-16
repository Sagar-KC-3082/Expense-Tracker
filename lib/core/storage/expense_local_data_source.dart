import '../../features/home/infrastructure/models/expense_model.dart';

abstract class ExpenseLocalDataSource {
  Future<void> saveExpense(ExpenseModel model);
  Future<List<ExpenseModel>> getExpenses();
  Future<void> deleteExpense(String id);
}
