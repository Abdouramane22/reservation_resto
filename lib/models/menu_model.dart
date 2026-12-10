class MenuModel {
  final String id;
  final DateTime date;
  final String service; // 'midi' ou 'soir'
  final String nomPlat;
  final String description;
  final double prix;
  final int stockRestant;

  const MenuModel({
    required this.id,
    required this.date,
    required this.service,
    required this.nomPlat,
    this.description = '',
    required this.prix,
    required this.stockRestant,
  });

  bool get disponible => stockRestant > 0;

  factory MenuModel.fromMap(String id, Map<String, dynamic> map) {
    return MenuModel(
      id: id,
      date: DateTime.parse(map['date'] as String),
      service: map['service'] as String? ?? 'midi',
      nomPlat: map['nomPlat'] as String? ?? '',
      description: map['description'] as String? ?? '',
      prix: (map['prix'] as num?)?.toDouble() ?? 0,
      stockRestant: (map['stockRestant'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'date': date.toIso8601String(),
    'service': service,
    'nomPlat': nomPlat,
    'description': description,
    'prix': prix,
    'stockRestant': stockRestant,
  };
}
