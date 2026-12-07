// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:expense_tracker/modules/expense.dart';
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
    testWidgets('shows the app title, welcome text and initial expense', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: Expenses()));

      expect(find.text('Expense Tracker'), findsOneWidget);
      expect(find.text('Welcome to Expense Tracker!'), findsOneWidget);
      expect(find.text('Flutter Course'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('opens the add-expense bottom sheet', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: Expenses()));

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      expect(find.text('Save Expense'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('cancels and closes the add-expense bottom sheet', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: Expenses()));

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Save Expense'), findsNothing);
    });
  });
}
