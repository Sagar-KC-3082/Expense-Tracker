import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/home/infrastructure/models/expense_model.dart';
import 'expense_local_data_source.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize this in main.dart');
});

final expenseLocalDataSourceProvider = Provider<ExpenseLocalDataSource>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesExpenseDataSource(prefs);
});

class SharedPreferencesExpenseDataSource implements ExpenseLocalDataSource {
  final SharedPreferences _prefs;
  static const String _expensesKey = 'expenses_data';

  SharedPreferencesExpenseDataSource(this._prefs);

  @override
  Future<void> saveExpense(ExpenseModel model) async {
    final expenses = await getExpenses();
    // Prepend new expense
    expenses.insert(0, model);
    await _saveAll(expenses);
  }

  @override
  Future<List<ExpenseModel>> getExpenses() async {
    final String? data = _prefs.getString(_expensesKey);
    if (data == null) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(data);
      return jsonList.map((json) => ExpenseModel.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> deleteExpense(String id) async {
    final expenses = await getExpenses();
    expenses.removeWhere((element) => element.id == id);
    await _saveAll(expenses);
  }

  Future<void> _saveAll(List<ExpenseModel> expenses) async {
    final List<Map<String, dynamic>> jsonList = expenses.map((e) => e.toJson()).toList();
    await _prefs.setString(_expensesKey, jsonEncode(jsonList));
  }
}
