import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/shared_preferences_provider.dart';

/// Constant map of supported category icons to stay tree-shake safe in release builds.
const Map<String, IconData> kCategoryIcons = {
  'restaurant': Icons.restaurant_rounded,
  'directions_car': Icons.directions_car_rounded,
  'local_mall': Icons.local_mall_rounded,
  'movie_creation': Icons.movie_creation_rounded,
  'receipt': Icons.receipt_rounded,
  'add_box': Icons.add_box_rounded,
  'school': Icons.school_rounded,
  'shopping_cart': Icons.shopping_cart_rounded,
  'work': Icons.work_rounded,
  'laptop_chromebook': Icons.laptop_chromebook_rounded,
  'trending_up': Icons.trending_up_rounded,
  'home': Icons.home_rounded,
  'star': Icons.star_rounded,
  'autorenew': Icons.autorenew_rounded,
  'account_balance_wallet': Icons.account_balance_wallet_rounded,
  'more_horiz': Icons.more_horiz_rounded,
  'pets': Icons.pets_rounded,
  'fitness_center': Icons.fitness_center_rounded,
  'flight': Icons.flight_rounded,
  'category': Icons.category_rounded,
};

String categoryIconKey(IconData icon) {
  for (final entry in kCategoryIcons.entries) {
    if (entry.value.codePoint == icon.codePoint) {
      return entry.key;
    }
  }
  return 'category';
}

IconData categoryIconFromKey(String? key) {
  return kCategoryIcons[key] ?? Icons.category_rounded;
}

class CategoryItem {
  final String id;
  final String name;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final String type; // 'EXPENSE' or 'INCOME'

  CategoryItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconKey': categoryIconKey(icon),
        'backgroundColor': backgroundColor.toARGB32(),
        'foregroundColor': foregroundColor.toARGB32(),
        'type': type,
      };

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      icon: categoryIconFromKey(json['iconKey'] as String?),
      backgroundColor: Color((json['backgroundColor'] as num).toInt()),
      foregroundColor: Color((json['foregroundColor'] as num).toInt()),
      type: json['type'] as String,
    );
  }
}

class CategoriesNotifier extends Notifier<List<CategoryItem>> {
  static const String _prefsKey = 'saved_categories_v1';
  bool _hasMutated = false;

  static List<CategoryItem> _defaultCategories() {
    return [
      // Expense Categories
      CategoryItem(
        id: 'cat_food',
        name: 'Food & Dining',
        icon: Icons.restaurant_rounded,
        backgroundColor: const Color(0xFFFFEAE6),
        foregroundColor: const Color(0xFFE26B3D),
        type: 'EXPENSE',
      ),
      CategoryItem(
        id: 'cat_trans',
        name: 'Transportation',
        icon: Icons.directions_car_rounded,
        backgroundColor: const Color(0xFFE0F2FE),
        foregroundColor: const Color(0xFF0284C7),
        type: 'EXPENSE',
      ),
      CategoryItem(
        id: 'cat_shopping',
        name: 'Shopping',
        icon: Icons.local_mall_rounded,
        backgroundColor: const Color(0xFFF3E8FF),
        foregroundColor: const Color(0xFF7C3AED),
        type: 'EXPENSE',
      ),
      CategoryItem(
        id: 'cat_entertainment',
        name: 'Entertainment',
        icon: Icons.movie_creation_rounded,
        backgroundColor: const Color(0xFFFCE7F3),
        foregroundColor: const Color(0xFFDB2777),
        type: 'EXPENSE',
      ),
      CategoryItem(
        id: 'cat_bills',
        name: 'Bills & Subscriptions',
        icon: Icons.receipt_rounded,
        backgroundColor: const Color(0xFFFEF3C7),
        foregroundColor: const Color(0xFFD97706),
        type: 'EXPENSE',
      ),
      CategoryItem(
        id: 'cat_health',
        name: 'Health & Medical',
        icon: Icons.add_box_rounded,
        backgroundColor: const Color(0xFFFEE2E2),
        foregroundColor: const Color(0xFFDC2626),
        type: 'EXPENSE',
      ),
      CategoryItem(
        id: 'cat_education',
        name: 'Education',
        icon: Icons.school_rounded,
        backgroundColor: const Color(0xFFE0F2FE),
        foregroundColor: const Color(0xFF0284C7),
        type: 'EXPENSE',
      ),
      CategoryItem(
        id: 'cat_groceries',
        name: 'Groceries',
        icon: Icons.shopping_cart_rounded,
        backgroundColor: const Color(0xFFD1FAE5),
        foregroundColor: const Color(0xFF059669),
        type: 'EXPENSE',
      ),

      // Income Categories
      CategoryItem(
        id: 'cat_salary',
        name: 'Salary',
        icon: Icons.work_rounded,
        backgroundColor: const Color(0xFFD1FAE5),
        foregroundColor: const Color(0xFF059669),
        type: 'INCOME',
      ),
      CategoryItem(
        id: 'cat_freelance',
        name: 'Freelance',
        icon: Icons.laptop_chromebook_rounded,
        backgroundColor: const Color(0xFFE0F2FE),
        foregroundColor: const Color(0xFF0284C7),
        type: 'INCOME',
      ),
      CategoryItem(
        id: 'cat_investment',
        name: 'Investment',
        icon: Icons.trending_up_rounded,
        backgroundColor: const Color(0xFFF3E8FF),
        foregroundColor: const Color(0xFF7C3AED),
        type: 'INCOME',
      ),
      CategoryItem(
        id: 'cat_rental',
        name: 'Rental Income',
        icon: Icons.home_rounded,
        backgroundColor: const Color(0xFFFEF3C7),
        foregroundColor: const Color(0xFFD97706),
        type: 'INCOME',
      ),
      CategoryItem(
        id: 'cat_bonus',
        name: 'Bonus',
        icon: Icons.star_rounded,
        backgroundColor: const Color(0xFFFFEAE6),
        foregroundColor: const Color(0xFFE26B3D),
        type: 'INCOME',
      ),
      CategoryItem(
        id: 'cat_refund',
        name: 'Refund',
        icon: Icons.autorenew_rounded,
        backgroundColor: const Color(0xFFE0F2FE),
        foregroundColor: const Color(0xFF0284C7),
        type: 'INCOME',
      ),
      CategoryItem(
        id: 'cat_pocket',
        name: 'Pocket Money',
        icon: Icons.account_balance_wallet_rounded,
        backgroundColor: const Color(0xFFFEF3C7),
        foregroundColor: const Color(0xFFD97706),
        type: 'INCOME',
      ),
      CategoryItem(
        id: 'cat_other',
        name: 'Other',
        icon: Icons.more_horiz_rounded,
        backgroundColor: const Color(0xFFE5E7EB),
        foregroundColor: const Color(0xFF4B5563),
        type: 'INCOME',
      ),
    ];
  }

  List<CategoryItem>? _decodeCategories(String? rawJson) {
    if (rawJson == null) return null;
    try {
      final decoded = jsonDecode(rawJson) as List<dynamic>;
      return decoded
          .map((item) => CategoryItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  @override
  List<CategoryItem> build() {
    _hasMutated = false;
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      final saved = _decodeCategories(prefs.getString(_prefsKey));
      if (saved != null) {
        return saved;
      }
      return _defaultCategories();
    }
    _loadCategories();
    return _defaultCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = _decodeCategories(prefs.getString(_prefsKey));
      if (saved != null && !_hasMutated && ref.mounted) {
        state = saved;
      }
    } catch (_) {
      // Keep default categories on error
    }
  }

  Future<void> _saveCategories(List<CategoryItem> categories) async {
    try {
      final prefs = ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
      final encoded = jsonEncode(categories.map((c) => c.toJson()).toList());
      await prefs.setString(_prefsKey, encoded);
    } catch (_) {
      // Ignore persistence errors
    }
  }

  Future<void> addCategory(String name, IconData icon, Color bg, Color fg, String type) async {
    _hasMutated = true;
    final next = [
      ...state,
      CategoryItem(
        id: 'cat_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        icon: icon,
        backgroundColor: bg,
        foregroundColor: fg,
        type: type.toUpperCase(),
      )
    ];
    state = next;
    await _saveCategories(next);
  }

  Future<void> removeCategory(String id) async {
    _hasMutated = true;
    final next = state.where((cat) => cat.id != id).toList();
    state = next;
    await _saveCategories(next);
  }
}

final categoriesProvider = NotifierProvider<CategoriesNotifier, List<CategoryItem>>(CategoriesNotifier.new);
