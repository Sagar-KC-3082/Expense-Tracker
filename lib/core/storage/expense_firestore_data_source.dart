import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/home/infrastructure/models/expense_model.dart';
import '../utils/firestore_logger.dart';
import 'expense_local_data_source.dart';

final expenseFirestoreDataSourceProvider = Provider<ExpenseFirestoreDataSource?>((ref) {
  try {
    return ExpenseFirestoreDataSource(FirebaseFirestore.instance);
  } catch (e) {
    // If Firebase isn't initialized yet, we return null so the app doesn't crash
    return null;
  }
});

class ExpenseFirestoreDataSource implements ExpenseLocalDataSource {
  final FirebaseFirestore _firestore;
  
  ExpenseFirestoreDataSource(this._firestore);
  
  CollectionReference get _expensesCollection => _firestore.collection('expenses');

  @override
  Future<void> saveExpense(ExpenseModel expense) async {
    try {
      await FirestoreLogger.logQuery(
        action: 'SET',
        collection: 'expenses',
        documentId: expense.id,
        data: expense.toJson(),
        query: () => _expensesCollection.doc(expense.id).set(expense.toJson()),
      );
    } catch (e) {
      print('Firebase save error: $e');
    }
  }

  @override
  Future<List<ExpenseModel>> getExpenses() async {
    try {
      final snapshot = await FirestoreLogger.logQuery(
        action: 'GET',
        collection: 'expenses',
        query: () => _expensesCollection.get(),
      );

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return ExpenseModel.fromJson(data);
      }).toList();
    } catch (e) {
      print('Firebase fetch error: $e');
      return [];
    }
  }

  @override
  Future<void> deleteExpense(String id) async {
    try {
      await FirestoreLogger.logQuery(
        action: 'DELETE',
        collection: 'expenses',
        documentId: id,
        query: () => _expensesCollection.doc(id).delete(),
      );
    } catch (e) {
      print('Firebase delete error: $e');
    }
  }
}
