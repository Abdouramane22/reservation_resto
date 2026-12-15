import '../core/utils/date_keys.dart';

class RechargeModel {
  final String id;
  final String studentId;
  final String studentNom;
  final String managerId;
  final int montant;
  final DateTime date;

  const RechargeModel({
    required this.id,
    required this.studentId,
    required this.studentNom,
    required this.managerId,
    required this.montant,
    required this.date,
  });

  factory RechargeModel.fromMap(String id, Map<String, dynamic> map) {
    return RechargeModel(
      id: id,
      studentId: map['studentId'] as String? ?? '',
      studentNom: map['studentNom'] as String? ?? '',
      managerId: map['managerId'] as String? ?? '',
      montant: (map['montant'] as num?)?.toInt() ?? 0,
      date: readDate(map['date']) ?? DateTime.now(),
    );
  }
}
