// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:expense_tracker/modules/expense.dart';
import 'package:expense_tracker/services/expense_api_service.dart';
import 'package:expense_tracker/services/auth_service.dart';
import 'package:expense_tracker/widgets/ExpenseItem/expense_item.dart';
import 'package:expense_tracker/widgets/ExpensesList/expenses_list.dart';
import 'package:expense_tracker/widgets/expenses.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Expense', () {
    test('stores its data and exposes the formatted date', () {
      final date = DateTime(2026, 12, 7);
      final expense = Expense(
        id: 'expense-1',
        title: 'Mercado',
        amount: 125.5,
        date: date,
        category: Category.food,
      );

      expect(expense.id, 'expense-1');
      expect(expense.title, 'Mercado');
      expect(expense.amount, 125.5);
      expect(expense.date, date);
      expect(expense.category, Category.food);
      expect(expense.formattedDate, formatter.format(date));
    });

    test('provides an icon for every expense category', () {
      expect(categoryIcons.keys, containsAll(Category.values));
      expect(categoryIcons.length, Category.values.length);
    });
  });

  group('ExpenseItem', () {
    testWidgets('shows the expense title, amount, date and category icon', (
      tester,
    ) async {
      final expense = Expense(
        id: 'expense-2',
        title: 'Passagem',
        amount: 89.9,
        date: DateTime(2026, 12, 7),
        category: Category.travel,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ExpenseItem(expense: expense)),
        ),
      );

      expect(find.text('Passagem'), findsOneWidget);
      expect(find.text(r'$89.90'), findsOneWidget);
      expect(find.text(expense.formattedDate), findsOneWidget);
      expect(find.byIcon(categoryIcons[Category.travel]!), findsOneWidget);
    });
  });

  group('ExpensesList', () {
    testWidgets('renders one item for each expense', (tester) async {
      final expenses = [
        Expense(
          id: '1',
          title: 'Almoço',
          amount: 30,
          date: DateTime(2026, 12, 7),
          category: Category.food,
        ),
        Expense(
          id: '2',
          title: 'Cinema',
          amount: 45,
          date: DateTime(2026, 12, 6),
          category: Category.entertainment,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ExpensesList(expenses: expenses)),
        ),
      );

      expect(find.byType(Card), findsNWidgets(expenses.length));
      expect(find.text('Almoço'), findsOneWidget);
      expect(find.text('Cinema'), findsOneWidget);
    });

    testWidgets('renders an empty list without items', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ExpensesList(expenses: [])),
        ),
      );

      expect(find.byType(Card), findsNothing);
      expect(find.byType(ExpenseItem), findsNothing);
    });
  });

  group('Expenses', () {
    testWidgets('shows the wallet summary and loaded expenses', (tester) async {
      final service = _FakeExpensesApiService([
        _expenseJson(
          id: 'initial-1',
          title: 'Mercado',
          amount: '125.50',
          category: 'food',
          date: '2026-12-07',
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: Expenses(
            service: service,
            onSessionExpired: () {},
            onLogout: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Minha carteira'), findsOneWidget);
      expect(find.text('Movimentações'), findsOneWidget);
      expect(find.text('R\$ 125,50'), findsNWidgets(2));
      expect(find.text('Mercado'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('opens the add-expense bottom sheet', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Expenses(
            service: _FakeExpensesApiService(),
            onSessionExpired: () {},
            onLogout: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nova despesa').last);
      await tester.pumpAndSettle();

      expect(find.text('Salvar despesa'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
    });

    testWidgets('cancels and closes the add-expense bottom sheet', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Expenses(
            service: _FakeExpensesApiService(),
            onSessionExpired: () {},
            onLogout: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nova despesa').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Salvar despesa'), findsNothing);
    });
  });
}

class _FakeExpensesApiService implements ExpensesApiService {
  _FakeExpensesApiService([List<Map<String, dynamic>>? initialExpenses])
    : expenses = initialExpenses ?? [];

  @override
  final String baseUrl = 'https://test.invalid';

  @override
  final AuthService authService = AuthService(baseUrl: 'https://test.invalid');

  final List<Map<String, dynamic>> expenses;
  var _nextId = 1;

  @override
  Future<List<Map<String, dynamic>>> findAll() async => List.of(expenses);

  @override
  Future<Map<String, dynamic>> createExpense({
    required String title,
    required String amount,
    required String category,
    required String date,
  }) async {
    final expense = _expenseJson(
      id: 'created-${_nextId++}',
      title: title,
      amount: amount,
      category: category,
      date: date,
    );
    expenses.add(expense);
    return expense;
  }

  @override
  Future<void> deleteExpense(String id) async {
    expenses.removeWhere((expense) => expense['id'] == id);
  }
}

Map<String, dynamic> _expenseJson({
  required String id,
  required String title,
  required String amount,
  required String category,
  required String date,
}) {
  return {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'date': date,
  };
}
