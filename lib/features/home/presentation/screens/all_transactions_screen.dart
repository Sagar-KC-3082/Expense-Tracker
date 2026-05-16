import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nepali_utils/nepali_utils.dart';
import '../../../../core/theme/app_colors.dart';
import '../../application/controllers/expense_controller.dart';
import '../../application/states/expense_state.dart';
import '../../infrastructure/dtos/expense_response.dart';
import '../widgets/expense_list_tile.dart';

class AllTransactionsScreen extends ConsumerWidget {
  const AllTransactionsScreen({super.key});

  String _getDateHeader(DateTime date) {
    final bs = date.toNepaliDateTime();
    final nowBs = NepaliDateTime.now();
    
    final normalizedNow = DateTime(nowBs.year, nowBs.month, nowBs.day);
    final normalizedDate = DateTime(bs.year, bs.month, bs.day);
    final difference = normalizedNow.difference(normalizedDate).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    return NepaliDateFormat('MMMM dd, yyyy').format(bs);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expenseControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Transactions'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Builder(
        builder: (context) {
          if (state is LoadingState) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is FailureState) {
            return Center(child: Text(state.failureResponse.message));
          }
          if (state is SuccessState<List<ExpenseResponse>>) {
            final allExpenses = state.data;
            if (allExpenses.isEmpty) {
              return Center(
                child: Text(
                  'No transactions yet.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              );
            }

            // Create grouped map securely maintaining chronologial order
            final Map<String, List<ExpenseResponse>> grouped = {};
            for (var expense in allExpenses) {
              final header = _getDateHeader(expense.date);
              if (!grouped.containsKey(header)) {
                grouped[header] = [];
              }
              grouped[header]!.add(expense);
            }

            // Flatten to a list of widgets for clean scrolling
            final List<Widget> slivers = [];
            for (final entry in grouped.entries) {
              slivers.add(
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 24, right: 24, top: 24, bottom: 8),
                    child: Text(
                      entry.key,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ),
                ),
              );
              slivers.add(
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = entry.value[index];
                      return ExpenseListTile(
                        expense: item,
                        onDelete: () {
                          ref.read(expenseControllerProvider.notifier).deleteExpense(item.id);
                        },
                      );
                    },
                    childCount: entry.value.length,
                  ),
                ),
              );
            }

            return CustomScrollView(
              slivers: [
                ...slivers,
                const SliverToBoxAdapter(child: SizedBox(height: 48)),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
