import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/storage/shared_prefs_expense_data_source.dart';
import '../../../../core/theme/app_colors.dart';

class CategoryItem {
  final String name;
  final Color color;
  final IconData icon;

  CategoryItem({required this.name, required this.color, required this.icon});

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'color': color.toARGB32(),
      'icon': icon.codePoint,
      'fontFamily': icon.fontFamily,
      'fontPackage': icon.fontPackage,
    };
  }

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      name: json['name'],
      color: Color(json['color']),
      icon: IconData(
        json['icon'],
        fontFamily: json['fontFamily'],
        fontPackage: json['fontPackage'],
      ),
    );
  }
}

final categoryControllerProvider = StateNotifierProvider<CategoryController, List<CategoryItem>>((ref) {
  return CategoryController(ref);
});

class CategoryController extends StateNotifier<List<CategoryItem>> {
  CategoryController(this.ref) : super(_defaultCategories) {
    _loadCustomCategories();
  }

  final Ref ref;
  static const String _storageKey = 'custom_categories';

  static final List<CategoryItem> _defaultCategories = [
    CategoryItem(name: 'Food', color: AppColors.accentAmber, icon: Icons.restaurant_rounded),
    CategoryItem(name: 'Travel', color: AppColors.accentDustBlue, icon: Icons.flight_rounded),
    CategoryItem(name: 'Bills', color: AppColors.error, icon: Icons.receipt_rounded),
    CategoryItem(name: 'Shopping', color: AppColors.accentMauve, icon: Icons.shopping_bag_rounded),
    CategoryItem(name: 'Health', color: AppColors.accentRose, icon: Icons.favorite_rounded),
    CategoryItem(name: 'Entertainment', color: AppColors.accentTeal, icon: Icons.movie_rounded),
    CategoryItem(name: 'Transport', color: AppColors.accentSage, icon: Icons.directions_bus_rounded),
    CategoryItem(name: 'Other', color: AppColors.primaryLight, icon: Icons.category_rounded),
  ];

  void _loadCustomCategories() {
    final prefs = ref.read(sharedPreferencesProvider);
    final data = prefs.getString(_storageKey);
    if (data != null) {
      try {
        final List<dynamic> jsonList = jsonDecode(data);
        final custom = jsonList.map((json) => CategoryItem.fromJson(json)).toList();
        state = [..._defaultCategories, ...custom];
      } catch (e) {
        // ignore
      }
    }
  }

  Future<void> addCategory(String name, Color color, IconData icon) async {
    final newItem = CategoryItem(name: name, color: color, icon: icon);
    final newCustomList = [...state.skip(_defaultCategories.length), newItem];
    
    final prefs = ref.read(sharedPreferencesProvider);
    final jsonList = newCustomList.map((c) => c.toJson()).toList();
    await prefs.setString(_storageKey, jsonEncode(jsonList));

    state = [..._defaultCategories, ...newCustomList];
  }
}
