import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../states/expense_state.dart';
import '../../infrastructure/repositories/expense_repository.dart';
import '../../infrastructure/dtos/expense_request.dart';
import '../../infrastructure/dtos/expense_response.dart';

final expenseControllerProvider = StateNotifierProvider.autoDispose<ExpenseController, BaseState>(
  (ref) => ExpenseController(ref),
);

class ExpenseController extends StateNotifier<BaseState> {
  ExpenseController(this._ref) : super(InitialState()) {
    loadExpenses();
  }

  final Ref _ref;

  ExpenseRepository get _repo => _ref.read(expenseRepositoryProvider);

  Future<void> loadExpenses() async {
    state = LoadingState();

    final result = await _repo.getExpenses();

    result.fold(
      (failure) => state = FailureState(failureResponse: failure),
      (success) {
        // Sort by date descending
        success.sort((a, b) => b.date.compareTo(a.date));
        state = SuccessState<List<ExpenseResponse>>(data: success);
      },
    );
  }

  Future<void> addExpense(ExpenseRequest request) async {
    // Keep reference to previous state in case we want to revert, but here we just show loading
    state = LoadingState();

    final result = await _repo.addExpense(request);

    result.fold(
      (failure) => state = FailureState(failureResponse: failure),
      (success) {
        // After success, reload it to reflect new state
        loadExpenses();
      },
    );
  }

  Future<void> deleteExpense(String id) async {
    state = LoadingState();

    final result = await _repo.deleteExpense(id);

    result.fold(
      (failure) => state = FailureState(failureResponse: failure),
      (success) {
        loadExpenses();
      },
    );
  }
}
