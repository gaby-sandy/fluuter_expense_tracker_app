import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

enum Category { food, travel, entertainment, shopping, bills, other }

final formatter = DateFormat.yMd();

const categoryIcons = {
  Category.food: Icons.fastfood,
  Category.travel: Icons.flight,
  Category.entertainment: Icons.movie,
  Category.shopping: Icons.shopping_cart,
  Category.bills: Icons.receipt_long,
  Category.other: Icons.category,
};

class Expense {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final Category category;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
  });

  String get formattedDate {
    return formatter.format(date);
  }
}
