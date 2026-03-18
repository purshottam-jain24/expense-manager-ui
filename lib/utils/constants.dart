import 'package:flutter/material.dart';
import '../models/transaction.dart';

class AppConstants {
  static const String appName = 'ExpenseWise';
  static const String dbName = 'expense_manager.db';
  static const int dbVersion = 1;

  static const List<CategoryData> categories = [
    CategoryData(name: 'Food & Dining', icon: Icons.restaurant_rounded, color: Color(0xFFFF6B6B)),
    CategoryData(name: 'Shopping', icon: Icons.shopping_bag_rounded, color: Color(0xFF6C63FF)),
    CategoryData(name: 'Transport', icon: Icons.directions_car_rounded, color: Color(0xFF00D2FF)),
    CategoryData(name: 'Entertainment', icon: Icons.movie_rounded, color: Color(0xFFFFAB40)),
    CategoryData(name: 'Bills & Utilities', icon: Icons.receipt_long_rounded, color: Color(0xFF00E676)),
    CategoryData(name: 'Health', icon: Icons.medical_services_rounded, color: Color(0xFFFF4081)),
    CategoryData(name: 'Education', icon: Icons.school_rounded, color: Color(0xFF448AFF)),
    CategoryData(name: 'Groceries', icon: Icons.local_grocery_store_rounded, color: Color(0xFF69F0AE)),
    CategoryData(name: 'Rent', icon: Icons.home_rounded, color: Color(0xFFCE93D8)),
    CategoryData(name: 'Salary', icon: Icons.account_balance_wallet_rounded, color: Color(0xFF00E676)),
    CategoryData(name: 'Freelance', icon: Icons.work_rounded, color: Color(0xFF00D2FF)),
    CategoryData(name: 'Investment', icon: Icons.trending_up_rounded, color: Color(0xFF6C63FF)),
    CategoryData(name: 'Transfer', icon: Icons.swap_horiz_rounded, color: Color(0xFF8C9EFF)),
    CategoryData(name: 'ATM', icon: Icons.atm_rounded, color: Color(0xFFFFD54F)),
    CategoryData(name: 'EMI', icon: Icons.credit_card_rounded, color: Color(0xFFEF5350)),
    CategoryData(name: 'Recharge', icon: Icons.phone_android_rounded, color: Color(0xFF26C6DA)),
    CategoryData(name: 'Insurance', icon: Icons.security_rounded, color: Color(0xFF7E57C2)),
    CategoryData(name: 'Gift', icon: Icons.card_giftcard_rounded, color: Color(0xFFFF8A80)),
    CategoryData(name: 'Other', icon: Icons.more_horiz_rounded, color: Color(0xFF90A4AE)),
  ];

  static CategoryData getCategoryData(String name) {
    return categories.firstWhere(
      (c) => c.name == name,
      orElse: () => categories.last,
    );
  }
}
