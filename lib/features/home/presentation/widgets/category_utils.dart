import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class CategoryUtils {
  static const Map<String, IconData> categoryIcons = {
    'Food': Icons.restaurant,
    'Travel': Icons.flight,
    'Bills': Icons.receipt,
    'Shopping': Icons.shopping_bag,
    'Health': Icons.favorite,
    'Entertainment': Icons.movie,
    'Other': Icons.category,
  };

  static const Map<String, Color> categoryColors = {
    'Food': AppColors.accentGreen,
    'Travel': AppColors.accentBlue,
    'Bills': AppColors.error,
    'Shopping': AppColors.accentPurple,
    'Health': AppColors.accentOrange,
    'Entertainment': AppColors.primary,
    'Other': AppColors.textSecondary,
  };

  static IconData getIcon(String category) {
    return categoryIcons[category] ?? Icons.category;
  }

  static Color getColor(String category) {
    return categoryColors[category] ?? AppColors.textSecondary;
  }
}
