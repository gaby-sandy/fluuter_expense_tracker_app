class CreditCard {
  final String id;
  final String name;
  final String lastFour;
  final String brand;
  final String creditLimit;
  final DateTime createdAt;

  const CreditCard({
    required this.id,
    required this.name,
    required this.lastFour,
    required this.brand,
    required this.creditLimit,
    required this.createdAt,
  });

  factory CreditCard.fromJson(Map<String, dynamic> json) {
    return CreditCard(
      id: json['id'] as String,
      name: json['name'] as String,
      lastFour: json['lastFour'] as String,
      brand: json['brand'] as String,
      creditLimit: json['creditLimit'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'lastFour': lastFour,
      'brand': brand,
      'creditLimit': creditLimit,
    };
  }
}
