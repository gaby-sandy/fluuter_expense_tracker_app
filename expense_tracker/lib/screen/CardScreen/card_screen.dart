import 'package:material_ui/material_ui.dart';

import '../../modules/credit_card.dart';
import '../../services/card_api_service.dart';
import '../../widgets/NewCard/new_card.dart';

class CardsScreen extends StatefulWidget {
  final CardApiService apiService;
  final VoidCallback onSessionExpired;
  final VoidCallback onLogout;

  const CardsScreen({
    super.key,
    required this.apiService,
    required this.onSessionExpired,
    required this.onLogout,
  });

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  List<CreditCard> _cards = [];
  bool _isLoading = true;
  bool _isSaving = false;
  bool _showValues = true;
  bool _sessionExpired = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    if (_sessionExpired) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final cards = await widget.apiService.findAll();
      if (!mounted) return;
      setState(() {
        _cards = cards;
      });
    } on SessionExpiredException {
      _handleSessionExpired();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Não foi possível carregar os cartões.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _handleSessionExpired() {
    if (!mounted || _sessionExpired) return;
    setState(() {
      _sessionExpired = true;
      _cards = [];
      _error = 'Sua sessão expirou.';
    });
    widget.onSessionExpired();
  }

  int _toCents(String value) {
    final parts = value.split('.');
    final reais = int.parse(parts.first);
    final centavos = parts.length == 2
        ? int.parse(parts[1].padRight(2, '0'))
        : 0;
    return reais * 100 + centavos;
  }

  int get _totalLimitInCents {
    return _cards.fold<int>(0, (total, card) {
      return total + _toCents(card.creditLimit);
    });
  }

  String _formatMoney(int cents) {
    final reais = (cents ~/ 100).toString();
    final centavos = (cents % 100).toString().padLeft(2, '0');
    final formattedReais = reais.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'R\$ $formattedReais,$centavos';
  }

  Future<void> _openAddCard() async {
    if (_isSaving || _isLoading || _sessionExpired) {
      return;
    }

    bool expiredDuringSave = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      showDragHandle: true,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () {
                  if (!_isSaving) {
                    Navigator.of(sheetContext).pop();
                  }
                },
                icon: const Icon(Icons.close),
              ),
            ),
            Flexible(
              child: NewCard(
                onSave:
                    ({
                      required String name,
                      required String lastFour,
                      required String brand,
                      required String creditLimit,
                    }) async {
                      if (_isSaving) {
                        throw StateError('Cadastro em andamento.');
                      }

                      setState(() {
                        _isSaving = true;
                      });

                      try {
                        final newCard = await widget.apiService.create(
                          name: name,
                          lastFour: lastFour,
                          brand: brand,
                          creditLimit: creditLimit,
                        );

                        if (!mounted) return;

                        setState(() {
                          _cards = [newCard, ..._cards];
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cartão cadastrado!')),
                        );
                      } on SessionExpiredException {
                        expiredDuringSave = true;
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                        rethrow;
                      } finally {
                        if (mounted) {
                          setState(() {
                            _isSaving = false;
                          });
                        }
                      }
                    },
              ),
            ),
          ],
        );
      },
    );

    if (expiredDuringSave && mounted) {
      _handleSessionExpired();
    }
  }

  Color _cardColor(CreditCard card) {
    final name = card.name.toLowerCase();
    if (name.contains('nubank')) {
      return const Color(0xFF7024A5);
    }
    if (name.contains('inter')) {
      return const Color(0xFFC85D16);
    }
    if (name.contains('itau') || name.contains('itaú')) {
      return const Color(0xFF174A91);
    }
    if (name.contains('bradesco')) {
      return const Color(0xFFAD123B);
    }
    if (name.contains('santander')) {
      return const Color(0xFFC62828);
    }
    return const Color(0xFF243B53);
  }

  Widget _buildSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF124E49), Color(0xFF087F73)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Limite total cadastrado',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 12),
          Text(
            _showValues ? _formatMoney(_totalLimitInCents) : 'R\$ •••••',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white24),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.credit_card, color: Colors.white),
              const SizedBox(width: 10),
              Text(
                '${_cards.length} cartões cadastrados',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCreditCard(CreditCard card) {
    final color = _cardColor(card);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.25)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.20),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  card.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.credit_card, color: Colors.white, size: 32),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            '•••• •••• •••• ${card.lastFour}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 26),
          const Text(
            'Limite de crédito',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  _showValues
                      ? _formatMoney(_toCents(card.creditLimit))
                      : 'R\$ •••••',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  card.brand,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.credit_card_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          const Text(
            'Nenhum cartão cadastrado',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Adicione seu primeiro cartão para '
            'acompanhar suas finanças.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _openAddCard,
            icon: const Icon(Icons.add),
            label: const Text('Adicionar cartão'),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(_error ?? 'Erro desconhecido', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _sessionExpired ? null : _loadCards,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _buildError();
    }

    return RefreshIndicator(
      onRefresh: _loadCards,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          _buildSummary(),
          const SizedBox(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Seus cartões',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              Text('${_cards.length} cartões'),
            ],
          ),
          const SizedBox(height: 16),
          if (_cards.isEmpty)
            _buildEmptyState()
          else
            ..._cards.map((card) => _buildCreditCard(card)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Meus cartões',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Ocultar valores',
            onPressed: () {
              setState(() {
                _showValues = !_showValues;
              });
            },
            icon: Icon(_showValues ? Icons.visibility : Icons.visibility_off),
          ),
          IconButton(
            tooltip: 'Atualizar cartões',
            onPressed: _isLoading || _isSaving || _sessionExpired
                ? null
                : _loadCards,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sair',
            onPressed: _isSaving ? null : widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _buildContent(),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'cards_fab',

        onPressed: _isLoading || _isSaving || _sessionExpired || _error != null
            ? null
            : _openAddCard,

        icon: const Icon(Icons.add),

        label: const Text('Novo cartão'),
      ),
    );
  }
}
