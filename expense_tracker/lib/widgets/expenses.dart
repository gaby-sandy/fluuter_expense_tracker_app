import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:expense_tracker/modules/expense.dart';
import 'package:expense_tracker/services/expense_api_service.dart';
import 'package:expense_tracker/widgets/ExpensesList/expenses_list.dart';
import 'package:expense_tracker/widgets/NewExpense/new_expense.dart';

class Expenses extends StatefulWidget {
  final ExpensesApiService service;
  final VoidCallback onSessionExpired;
  final VoidCallback onLogout;

  const Expenses({
    super.key,
    required this.service,
    required this.onSessionExpired,
    required this.onLogout,
  });

  @override
  State<Expenses> createState() => _ExpensesState();
}

class _ExpensesState extends State<Expenses> {
  late final ExpensesApiService _service;

  List<Expense> _expenses = [];

  bool _loading = true;
  bool _saving = false;
  bool _sessionExpired = false;

  String? _error;

  final _currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();

    _service = widget.service;

    _load();
  }

  // ==========================================
  // CONVERTER JSON PARA EXPENSE
  // ==========================================

  Expense _decode(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];

    final amount = double.tryParse(json['amount'].toString());

    final date = DateTime.tryParse(json['date'].toString());

    final categories = Category.values.where((c) => c.name == json['category']);

    if (id is! String ||
        id.isEmpty ||
        title is! String ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        date == null ||
        categories.isEmpty) {
      throw const FormatException(
        'Despesa incompatível com o modelo Flutter. '
        'Confira os campos e categorias da API.',
      );
    }

    return Expense(
      id: id,
      title: title,
      amount: amount,
      date: date,
      category: categories.first,
    );
  }

  // ==========================================
  // SESSÃO EXPIRADA
  // ==========================================

  void _handleSessionExpired() {
    if (!mounted || _sessionExpired) return;

    setState(() {
      _sessionExpired = true;
      _expenses = [];
      _error = 'Sua sessão expirou.';
    });

    widget.onSessionExpired();
  }

  // ==========================================
  // CARREGAR DESPESAS
  // ==========================================

  Future<void> _load() async {
    if (_saving || _sessionExpired) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _service.findAll();

      final result = response.map(_decode).toList();

      result.sort((a, b) => b.date.compareTo(a.date));

      if (!mounted) return;

      setState(() {
        _expenses = result;
      });
    } on ExpenseSessionExpiredException {
      _handleSessionExpired();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // ==========================================
  // CADASTRAR DESPESA
  // ==========================================

  Future<void> _add(Expense expense) async {
    if (_saving || _sessionExpired) {
      throw StateError('Não foi possível iniciar o cadastro.');
    }

    setState(() {
      _saving = true;
    });

    try {
      final json = await _service.createExpense(
        title: expense.title,
        amount: expense.amount.toStringAsFixed(2),
        category: expense.category.name,
        date: DateFormat('yyyy-MM-dd').format(expense.date),
      );

      final created = _decode(json);

      if (!mounted) return;

      setState(() {
        _expenses = [created, ..._expenses.where((e) => e.id != created.id)];

        _expenses.sort((a, b) => b.date.compareTo(a.date));
      });
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ==========================================
  // ABRIR FORMULÁRIO
  // ==========================================

  Future<void> _open() async {
    if (_loading || _saving || _sessionExpired || _error != null) {
      return;
    }

    bool expiredDuringSave = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,

      builder: (sheetContext) {
        return NewExpense(
          onAddExpense: (expense) async {
            try {
              await _add(expense);
            } on ExpenseSessionExpiredException {
              expiredDuringSave = true;

              if (sheetContext.mounted &&
                  ModalRoute.of(sheetContext)?.isCurrent == true) {
                Navigator.of(sheetContext).pop();
              }

              rethrow;
            }
          },
        );
      },
    );

    if (expiredDuringSave && mounted) {
      _handleSessionExpired();
    }
  }

  // ==========================================
  // TOTAL DE DESPESAS
  // ==========================================

  int get _totalCents {
    return _expenses.fold<int>(0, (sum, expense) {
      return sum + (expense.amount * 100).round();
    });
  }

  // ==========================================
  // RESUMO FINANCEIRO
  // ==========================================

  Widget _buildSummary() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: const Color(0xFF075E50),
        borderRadius: BorderRadius.circular(26),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: Colors.white70,
          ),

          const SizedBox(height: 18),

          const Text(
            'Total de despesas',
            style: TextStyle(color: Colors.white70),
          ),

          const SizedBox(height: 6),

          Text(
            _loading || _error != null
                ? '—'
                : _currency.format(_totalCents / 100),

            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            '${_expenses.length} registros'
            '${_error != null ? ' em memória' : ''}',

            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ERRO
  // ==========================================

  Widget _buildError() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            const Icon(Icons.cloud_off, size: 40),

            const SizedBox(height: 12),

            Text(_error!, textAlign: TextAlign.center),

            const SizedBox(height: 12),

            FilledButton.icon(
              onPressed: _sessionExpired ? null : _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // ESTADO VAZIO
  // ==========================================

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),

      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),

          const SizedBox(height: 16),

          const Text(
            'Nenhuma despesa cadastrada',

            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          const Text(
            'Adicione sua primeira movimentação.',
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          FilledButton.icon(
            onPressed: _open,
            icon: const Icon(Icons.add),
            label: const Text('Nova despesa'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INTERFACE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Minha carteira',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        actions: [
          IconButton(
            tooltip: 'Atualizar',

            onPressed: _loading || _saving || _sessionExpired ? null : _load,

            icon: const Icon(Icons.refresh_rounded),
          ),

          IconButton(
            tooltip: 'Sair',

            onPressed: _saving ? null : widget.onLogout,

            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'expenses_fab',

        onPressed: _loading || _saving || _sessionExpired || _error != null
            ? null
            : _open,

        icon: const Icon(Icons.add),

        label: const Text('Nova despesa'),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),

            child: RefreshIndicator(
              onRefresh: () async {
                if (!_loading && !_saving && !_sessionExpired) {
                  await _load();
                }
              },

              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),

                physics: const AlwaysScrollableScrollPhysics(),

                children: [
                  _buildSummary(),

                  const SizedBox(height: 28),

                  Text(
                    'Movimentações',

                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    _buildError()
                  else if (_expenses.isEmpty)
                    _buildEmptyState()
                  else
                    ExpensesList(expenses: _expenses),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
