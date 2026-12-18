import 'package:material_ui/material_ui.dart';

import '../../modules/credit_card.dart';

class CreditCardWidget extends StatelessWidget {
  final CreditCard card;

  const CreditCardWidget({super.key, required this.card});

  Color get cardColor {
    final name = card.name.toLowerCase();

    if (name.contains('nubank')) {
      return const Color(0xFF7024A5);
    }

    if (name.contains('inter')) {
      return const Color(0xFFD96B19);
    }

    return const Color(0xFF243B53);
  }

  @override
  Widget build(BuildContext context) {
    final parts = card.creditLimit.split('.');
    final reais = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    final centavos = parts.length > 1 ? parts[1] : '00';

    return Container(
      width: double.infinity,
      height: 200,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  card.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.credit_card, color: Colors.white),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '•••• •••• •••• ${card.lastFour}',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const Spacer(),
          const Text(
            'Limite de crédito',
            style: TextStyle(color: Colors.white70),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'R\$ $reais,$centavos',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(card.brand, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }
}
