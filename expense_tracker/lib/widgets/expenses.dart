import 'package:expense_tracker/widgets/NewExpense/new_expense.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expense_tracker/widgets/ExpensesList/expenses_list.dart';
import 'package:expense_tracker/modules/expense.dart';

class Expenses extends StatefulWidget {
  const Expenses({super.key});

  @override
  State<Expenses> createState() => _ExpensesState();
}

class _ExpensesState extends State<Expenses> {
  final List<Expense> _registeredExpenses = [
    Expense(
      id: 'e1',
      title: 'Flutter Course',
      amount: 19.99,
      date: DateTime.now(),
      category: Category.food,
    ), // ← removi o `;` extra que estava aqui
  ];

  void _openNewExpenseModal() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => NewExpense(onAddExpense: _addExpense),
    ); // obrigatorio passar o context que contem informações sobre a arvore de widgets e o builder que é uma função que retorna um widget
  }

  void _addExpense(Expense expense) {
    setState(() {
      _registeredExpenses.add(expense);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Tracker'),
        actions: [
          IconButton(onPressed: _openNewExpenseModal, icon: Icon(Icons.add)),
        ],
      ),
      body: Column(
        children: [
          const Text('Welcome to Expense Tracker!'),
          Expanded(child: ExpensesList(expenses: _registeredExpenses)),
        ],
      ),
    );
  }
}
