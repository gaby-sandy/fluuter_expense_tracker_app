import 'package:expense_tracker/widgets/ExpenseItem/expense_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expense_tracker/modules/expense.dart';

class ExpensesList extends StatelessWidget {
  const ExpensesList({super.key, required this.expenses});

  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: expenses.length,
      itemBuilder: (context, index) => ExpenseItem(expense: expenses[index]),
    );
  }
}
