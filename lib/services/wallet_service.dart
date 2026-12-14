import '../models/recharge_model.dart';
import '../models/results.dart';
import '../models/user_model.dart';

abstract class WalletService {
  /// Gérant : étudiants (filtre nom/email, insensible à la casse).
  Stream<List<UserModel>> etudiants({String recherche = ''});

  /// Gérant : crédite le compte (1 ≤ montant ≤ 100 000 FCFA) et enregistre
  /// la recharge dans la même transaction.
  Future<RechargeResult> recharger({
    required String studentId,
    required int montant,
  });

  /// Gérant : historique des recharges, plus récentes d'abord.
  Stream<List<RechargeModel>> recharges({String? studentId, int limite = 50});
}
