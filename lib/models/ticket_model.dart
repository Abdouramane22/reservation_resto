import '../core/utils/date_keys.dart';
import '../core/utils/ids.dart';

enum TicketStatus { active, used, cancelled, expired }

class TicketModel {
  /// Identifiant = qrToken (UUID v4 aléatoire), distinct de l'id de commande.
  final String id;
  final String commandeId;
  final String studentId;
  final TicketStatus statut;
  final String nomPlat;
  final String service;
  final String dateService;
  final String reference;
  final DateTime? usedAt;
  final String? scannePar;

  const TicketModel({
    required this.id,
    required this.commandeId,
    required this.studentId,
    required this.statut,
    required this.nomPlat,
    required this.service,
    required this.dateService,
    required this.reference,
    this.usedAt,
    this.scannePar,
  });

  bool get used => statut == TicketStatus.used;

  /// Texte encodé dans le QR code.
  String get qrPayload => '$payloadPrefix$id';

  static const payloadPrefix = 'abinci:v1:';

  /// Extrait le jeton d'un contenu de QR, ou null si le format est invalide.
  static String? tokenFromPayload(String raw) {
    final text = raw.trim();
    if (!text.startsWith(payloadPrefix)) return null;
    final token = text.substring(payloadPrefix.length);
    return isUuidV4(token) ? token : null;
  }

  factory TicketModel.fromMap(String id, Map<String, dynamic> map) {
    return TicketModel(
      id: id,
      commandeId: map['commandeId'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      statut: TicketStatus.values.firstWhere(
        (s) => s.name == map['statut'],
        // Un statut inconnu ne doit jamais rendre un ticket utilisable.
        orElse: () => TicketStatus.cancelled,
      ),
      nomPlat: map['nomPlat'] as String? ?? '',
      service: map['service'] as String? ?? 'midi',
      dateService: map['dateService'] as String? ?? '',
      reference: map['reference'] as String? ?? '',
      usedAt: readDate(map['usedAt']),
      scannePar: map['scannePar'] as String?,
    );
  }

  TicketModel copyWith({
    TicketStatus? statut,
    DateTime? usedAt,
    String? scannePar,
  }) => TicketModel(
    id: id,
    commandeId: commandeId,
    studentId: studentId,
    statut: statut ?? this.statut,
    nomPlat: nomPlat,
    service: service,
    dateService: dateService,
    reference: reference,
    usedAt: usedAt ?? this.usedAt,
    scannePar: scannePar ?? this.scannePar,
  );
}
