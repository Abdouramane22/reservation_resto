class OrderModel {
  final String id;
  final String studentId;
  final String menuId;
  final String nomPlat;
  final String service; // 'midi' ou 'soir'
  final double prix;
  final DateTime date;
  final String statut; // 'commandee' ou 'servie'

  const OrderModel({
    required this.id,
    required this.studentId,
    required this.menuId,
    required this.nomPlat,
    required this.service,
    required this.prix,
    required this.date,
    this.statut = 'commandee',
  });

  factory OrderModel.fromMap(String id, Map<String, dynamic> map) {
    return OrderModel(
      id: id,
      studentId: map['studentId'] as String? ?? '',
      menuId: map['menuId'] as String? ?? '',
      nomPlat: map['nomPlat'] as String? ?? '',
      service: map['service'] as String? ?? 'midi',
      prix: (map['prix'] as num?)?.toDouble() ?? 0,
      date: DateTime.parse(map['date'] as String),
      statut: map['statut'] as String? ?? 'commandee',
    );
  }

  Map<String, dynamic> toMap() => {
    'studentId': studentId,
    'menuId': menuId,
    'nomPlat': nomPlat,
    'service': service,
    'prix': prix,
    'date': date.toIso8601String(),
    'statut': statut,
  };
}
