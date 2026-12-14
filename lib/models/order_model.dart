import '../core/utils/date_keys.dart';

abstract final class OrderStatus {
  static const commandee = 'commandee';
  static const servie = 'servie';
  static const annulee = 'annulee';
  static const values = [commandee, servie, annulee];
}

class OrderModel {
  /// Identifiant déterministe `uid_menuId` : un seul repas par étudiant et par menu.
  final String id;
  final String studentId;
  final String menuId;
  final String nomPlat;
  final int prix;
  final String service;
  final String dateService; // yyyy-MM-dd
  final DateTime dateCommande;
  final String statut;
  final String ticketId;
  final String reference;
  final DateTime? servieLe;

  const OrderModel({
    required this.id,
    required this.studentId,
    required this.menuId,
    required this.nomPlat,
    required this.prix,
    required this.service,
    required this.dateService,
    required this.dateCommande,
    required this.statut,
    required this.ticketId,
    required this.reference,
    this.servieLe,
  });

  bool get aRetirer => statut == OrderStatus.commandee;
  bool get servie => statut == OrderStatus.servie;

  factory OrderModel.fromMap(String id, Map<String, dynamic> map) {
    return OrderModel(
      id: id,
      studentId: map['studentId'] as String? ?? '',
      menuId: map['menuId'] as String? ?? '',
      nomPlat: map['nomPlat'] as String? ?? '',
      prix: (map['prix'] as num?)?.toInt() ?? 0,
      service: map['service'] as String? ?? 'midi',
      dateService: map['dateService'] as String? ?? '',
      // Le serverTimestamp est null tant que l'écriture n'est pas confirmée.
      dateCommande: readDate(map['dateCommande']) ?? DateTime.now(),
      statut: map['statut'] as String? ?? OrderStatus.commandee,
      ticketId: map['ticketId'] as String? ?? '',
      reference: map['reference'] as String? ?? '',
      servieLe: readDate(map['servieLe']),
    );
  }

  OrderModel copyWith({String? statut, DateTime? servieLe}) => OrderModel(
    id: id,
    studentId: studentId,
    menuId: menuId,
    nomPlat: nomPlat,
    prix: prix,
    service: service,
    dateService: dateService,
    dateCommande: dateCommande,
    statut: statut ?? this.statut,
    ticketId: ticketId,
    reference: reference,
    servieLe: servieLe ?? this.servieLe,
  );
}
