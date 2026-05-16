import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../application/controllers/category_controller.dart';
import 'dart:math';

class AddCategoryDialog extends ConsumerStatefulWidget {
  const AddCategoryDialog({super.key});

  @override
  ConsumerState<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends ConsumerState<AddCategoryDialog> {
  final _nameController = TextEditingController();

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final colors = [
      AppColors.accentAmber,
      AppColors.accentSage,
      AppColors.accentDustBlue,
      AppColors.accentRose,
      AppColors.accentMauve,
      AppColors.accentTeal,
      AppColors.primary,
      AppColors.accentGold,
    ];
    
    final color = colors[Random().nextInt(colors.length)];
    final icon = Icons.label_important;

    ref.read(categoryControllerProvider.notifier).addCategory(name, color, icon);
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('New Category'),
      content: TextField(
        controller: _nameController,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'e.g. Subscriptions, Gym...',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
