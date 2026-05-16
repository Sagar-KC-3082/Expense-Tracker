import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nepali_utils/nepali_utils.dart';
import '../../../../core/theme/app_colors.dart';
import '../../infrastructure/dtos/expense_response.dart';
import '../../application/controllers/category_controller.dart';
import 'category_icon.dart';

class ExpenseListTile extends ConsumerWidget {
  final ExpenseResponse expense;
  final VoidCallback onDelete;
  final bool isFlat;

  const ExpenseListTile({
    super.key,
    required this.expense,
    required this.onDelete,
    this.isFlat = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryControllerProvider);
    final CategoryItem categoryItem = categories.firstWhere(
      (c) => c.name == expense.category,
      orElse: () => CategoryItem(name: expense.category, color: AppColors.textSecondary, icon: Icons.category),
    );

    final nepaliDate = expense.date.toNepaliDateTime();
    final formattedDate = NepaliDateFormat('MMM dd, yyyy').format(nepaliDate);

    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isFlat ? 0 : 12,
        vertical: isFlat ? 6 : 8,
      ),
      child: Row(
        children: [
          CategoryIcon(color: categoryItem.color, icon: categoryItem.icon, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.note != null && expense.note!.isNotEmpty
                      ? expense.note!
                      : formattedDate,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  expense.category,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: Colors.black45,
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Rs. ${expense.amount.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
          ),
        ],
      ),
    );

    return Dismissible(
      key: Key(expense.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(isFlat ? 8 : 12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 20),
      ),
      child: isFlat
          ? content
          : Card(
              margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: content,
            ),
    );
  }
}
