class TicketModel {
  final String id;
  final String commandeId;
  final String studentId;
  final String
  qrToken; // contenu du QR : identifiant aléatoire, rien de sensible
  final bool used;

  const TicketModel({
    required this.id,
    required this.commandeId,
    required this.studentId,
    required this.qrToken,
    this.used = false,
  });

  factory TicketModel.fromMap(String id, Map<String, dynamic> map) {
    return TicketModel(
      id: id,
      commandeId: map['commandeId'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      qrToken: map['qrToken'] as String? ?? '',
      used: map['used'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'commandeId': commandeId,
    'studentId': studentId,
    'qrToken': qrToken,
    'used': used,
  };

  TicketModel copyWith({bool? used}) => TicketModel(
    id: id,
    commandeId: commandeId,
    studentId: studentId,
    qrToken: qrToken,
    used: used ?? this.used,
  );
}
