import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:nepali_date_picker/nepali_date_picker.dart' as picker;
import '../../../../core/theme/app_colors.dart';
import '../../application/controllers/expense_controller.dart';
import '../../application/controllers/category_controller.dart';
import '../../infrastructure/dtos/expense_request.dart';
import '../widgets/add_category_dialog.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  NepaliDateTime _selectedDate = NepaliDateTime.now();
  String _selectedCategory = 'Food';

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _saveExpense() {
    if (_amountController.text.isEmpty) return;
    
    final amountParsed = double.tryParse(_amountController.text);
    if (amountParsed == null || amountParsed <= 0) return;

    final request = ExpenseRequest(
      amount: amountParsed,
      category: _selectedCategory,
      date: _selectedDate.toDateTime(),
      note: _noteController.text.trim(),
    );

    ref.read(expenseControllerProvider.notifier).addExpense(request);
    Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final picked = await picker.showAdaptiveDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: NepaliDateTime(2000),
      lastDate: NepaliDateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _addNewCategory() async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => const AddCategoryDialog(),
    );
    if (result != null && result.isNotEmpty) {
      setState(() {
        _selectedCategory = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoryControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Expense'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Amount Input
            Center(
              child: Text(
                'Amount',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 48,
                  ),
              decoration: InputDecoration(
                hintText: '0.00',
                hintStyle: TextStyle(color: AppColors.textSecondary.withValues(alpha: 0.5)),
                prefixText: 'Rs. ',
                prefixStyle: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 48,
                    ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
            const SizedBox(height: 40),
            
            // Category Selection
            Text(
              'Category',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...categories.map((c) {
                  final isSelected = _selectedCategory == c.name;
                  return ChoiceChip(
                    label: Text(c.name),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedCategory = c.name);
                      }
                    },
                    backgroundColor: AppColors.surface,
                    selectedColor: c.color.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected ? c.color : AppColors.textSecondary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: isSelected ? c.color : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }),
                ActionChip(
                  label: const Text('Add New'),
                  avatar: const Icon(Icons.add, size: 16),
                  onPressed: _addNewCategory,
                  backgroundColor: AppColors.background,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Date Picker
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Date',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              trailing: Text(
                NepaliDateFormat('MMM dd, yyyy').format(_selectedDate),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.primary,
                ),
              ),
              onTap: _pickDate,
            ),
            const Divider(color: AppColors.border),
            const SizedBox(height: 16),

            // Note
            Text(
              'Note',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                hintText: 'What was this for?',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 48),

            // Save Button
            ElevatedButton(
              onPressed: _saveExpense,
              child: const Text('Save Expense'),
            ),
          ],
        ),
      ),
    );
  }
}
