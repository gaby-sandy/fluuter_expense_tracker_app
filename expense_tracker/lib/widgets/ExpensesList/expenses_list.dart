import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:expense_tracker/modules/expense.dart';

class ExpensesList extends StatelessWidget {
  const ExpensesList({super.key, required this.expenses});
  final List<Expense> expenses;
  static const labels = {
    'food': 'Alimentação',
    'travel': 'Viagem',
    'entertainment': 'Lazer',
    'shopping': 'Compras',
    'bills': 'Contas',
    'other': 'Outros',
  };
  static const icons = {
    'food': Icons.restaurant,
    'travel': Icons.flight_takeoff,
    'entertainment': Icons.movie_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'bills': Icons.receipt_long,
    'other': Icons.category_outlined,
  };
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    if (expenses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined, size: 48),
            SizedBox(height: 12),
            Text('Nenhuma despesa cadastrada'),
            Text('Adicione sua primeira movimentação.'),
          ],
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: expenses.length,
      separatorBuilder: (_, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final e = expenses[index];
        return Card(
          key: ValueKey(e.id),
          elevation: 0,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.secondaryContainer,
                  foregroundColor: scheme.onSecondaryContainer,
                  child: Icon(
                    icons[e.category.name] ?? Icons.category_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${labels[e.category.name] ?? e.category.name} · ${DateFormat('dd/MM/yyyy').format(e.date)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    currency.format(e.amount),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
