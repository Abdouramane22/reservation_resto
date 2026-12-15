import '../core/utils/date_keys.dart';

/// Services de restauration.
abstract final class MealService {
  static const midi = 'midi';
  static const soir = 'soir';
  static const values = [midi, soir];
}

class MenuModel {
  /// Identifiant Firestore : `yyyy-MM-dd_midi` / `yyyy-MM-dd_soir`.
  final String id;
  final DateTime date;
  final String service; // MealService.midi | MealService.soir
  final String nomPlat;
  final String description;

  /// Prix en FCFA (entier).
  final int prix;
  final int stockRestant;
  final int stockInitial;
  final bool actif;

  const MenuModel({
    required this.id,
    required this.date,
    required this.service,
    required this.nomPlat,
    this.description = '',
    required this.prix,
    required this.stockRestant,
    int? stockInitial,
    this.actif = true,
  }) : stockInitial = stockInitial ?? stockRestant;

  bool get disponible => actif && stockRestant > 0;

  String get dateKey => dateKeyOf(date);

  factory MenuModel.fromMap(String id, Map<String, dynamic> map) {
    final key = map['dateKey'];
    final DateTime date = (key is String && isValidDateKey(key))
        ? parseDateKey(key)
        : (readDate(map['date']) ?? DateTime.now());
    final restant = (map['stockRestant'] as num?)?.toInt() ?? 0;
    return MenuModel(
      id: id,
      date: dayOnly(date),
      service: map['service'] as String? ?? MealService.midi,
      nomPlat: map['nomPlat'] as String? ?? '',
      description: map['description'] as String? ?? '',
      prix: (map['prix'] as num?)?.toInt() ?? 0,
      stockRestant: restant,
      stockInitial: (map['stockInitial'] as num?)?.toInt() ?? restant,
      actif: map['actif'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'dateKey': dateKey,
    'service': service,
    'nomPlat': nomPlat,
    'description': description,
    'prix': prix,
    'stockInitial': stockInitial,
    'stockRestant': stockRestant,
    'actif': actif,
  };

  MenuModel copyWith({int? stockRestant, bool? actif}) => MenuModel(
    id: id,
    date: date,
    service: service,
    nomPlat: nomPlat,
    description: description,
    prix: prix,
    stockRestant: stockRestant ?? this.stockRestant,
    stockInitial: stockInitial,
    actif: actif ?? this.actif,
  );
}
