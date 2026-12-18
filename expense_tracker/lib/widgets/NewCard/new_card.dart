import 'package:material_ui/material_ui.dart';

class NewCard extends StatefulWidget {
  final Future<void> Function({
    required String name,
    required String lastFour,
    required String brand,
    required String creditLimit,
  })
  onSave;

  const NewCard({super.key, required this.onSave});

  @override
  State<NewCard> createState() => _NewCardState();
}

class _NewCardState extends State<NewCard> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _lastFourController = TextEditingController();
  final _limitController = TextEditingController();

  String _brand = 'Mastercard';

  bool _isSaving = false;
  String? _error;

  Future<void> _submit() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final raw = _limitController.text.trim().replaceAll(',', '.');

    final parts = raw.split('.');

    final creditLimit =
        '${parts.first}.'
        '${parts.length == 2 ? parts[1].padRight(2, '0') : '00'}';

    try {
      await widget.onSave(
        name: _nameController.text.trim(),
        lastFour: _lastFourController.text.trim(),
        brand: _brand,
        creditLimit: creditLimit,
      );

      if (!mounted) return;

      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Não foi possível cadastrar o cartão.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lastFourController.dispose();
    _limitController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.credit_card, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Novo cartão',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nameController,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Nome do cartão',
                hintText: 'Ex.: Nubank',
                prefixIcon: Icon(Icons.credit_card),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final name = value?.trim() ?? '';

                if (name.isEmpty || name.length > 100) {
                  return 'Informe um nome válido';
                }

                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _lastFourController,
              enabled: !_isSaving,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Últimos quatro dígitos',
                hintText: '4821',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (!RegExp(r'^\d{4}$').hasMatch(value ?? '')) {
                  return 'Informe quatro dígitos';
                }

                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _limitController,
              enabled: !_isSaving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Limite de crédito',
                prefixText: 'R\$ ',
                hintText: '2000,00',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';

                if (!RegExp(r'^(0|[1-9]\d{0,9})([.,]\d{1,2})?$')
                    .hasMatch(text)) {
                  return 'Informe um limite válido';
                }

                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _brand,
              decoration: const InputDecoration(
                labelText: 'Bandeira',
                border: OutlineInputBorder(),
              ),
              items: ['Mastercard', 'Visa', 'Elo', 'Amex', 'Outros'].map((
                brand,
              ) {
                return DropdownMenuItem<String>(
                  value: brand,
                  child: Text(brand),
                );
              }).toList(),
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _brand = value;
                        });
                      }
                    },
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Salvar cartão'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
