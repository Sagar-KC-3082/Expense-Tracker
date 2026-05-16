import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/storage/expense_local_data_source.dart';
import '../../../../core/storage/expense_firestore_data_source.dart';
import '../../../../core/storage/shared_prefs_expense_data_source.dart';
import '../models/expense_model.dart';
import '../dtos/expense_request.dart';
import '../dtos/expense_response.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final localDataSource = ref.watch(expenseLocalDataSourceProvider);
  final firestoreDataSource = ref.watch(expenseFirestoreDataSourceProvider);
  return ExpenseRepository(localDataSource, firestoreDataSource);
});

class ExpenseRepository {
  final ExpenseLocalDataSource _localDataSource;
  final ExpenseFirestoreDataSource? _firestoreDataSource;
  final _uuid = const Uuid();

  ExpenseRepository(this._localDataSource, this._firestoreDataSource);

  Future<Either<FailureResponse, ExpenseResponse>> addExpense(
    ExpenseRequest request,
  ) async {
    try {
      final model = ExpenseModel(
        id: _uuid.v4(),
        amount: request.amount,
        category: request.category,
        date: request.date,
        note: request.note,
      );

      // Dual write: Local first, and Firebase if initialized
      await _localDataSource.saveExpense(model);
      if (_firestoreDataSource != null) {
        await _firestoreDataSource!.saveExpense(model);
      }

      final response = ExpenseResponse(
        id: model.id,
        amount: model.amount,
        category: model.category,
        date: model.date,
        note: model.note,
      );

      return Right(response);
    } catch (e) {
      return Left(FailureResponse(message: e.toString()));
    }
  }

  Future<Either<FailureResponse, List<ExpenseResponse>>> getExpenses() async {
    try {
   /*   List<ExpenseModel> expenseList = [];
      // For speed and offline capability, always fetch from local.
      final localData = await _localDataSource.getExpenses();
      if (localData.isEmpty) {
        final firebaseData = await _firestoreDataSource!.getExpenses();
        firebaseData.forEach((data) => _localDataSource.saveExpense(data));
        expenseList = firebaseData;
      } else {
        expenseList = localData;
      }*/
      final expenseList = await _firestoreDataSource!.getExpenses();

      final responses = expenseList
          .map(
            (model) => ExpenseResponse(
              id: model.id,
              amount: model.amount,
              category: model.category,
              date: model.date,
              note: model.note,
            ),
          )
          .toList();

      return Right(responses);
    } catch (e) {
      return Left(FailureResponse(message: e.toString()));
    }
  }

  Future<Either<FailureResponse, bool>> deleteExpense(String id) async {
    try {
      await _localDataSource.deleteExpense(id);
      if (_firestoreDataSource != null) {
        await _firestoreDataSource!.deleteExpense(id);
      }
      return const Right(true);
    } catch (e) {
      return Left(FailureResponse(message: e.toString()));
    }
  }
}
