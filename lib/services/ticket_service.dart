import '../models/results.dart';
import '../models/ticket_model.dart';

abstract class TicketService {
  /// Lecture seule : valide | dejaUtilise | annule | invalide.
  Future<TicketCheck> verifier(String qrPayload);

  /// Transaction atomique : servi | dejaUtilise | annule | invalide.
  /// Deux validations simultanées : une seule reçoit `servi`.
  Future<TicketCheck> validerRetrait(String qrPayload);

  /// Agent : ses dernières validations, plus récentes d'abord.
  Stream<List<TicketModel>> validationsRecentes({int limite = 30});
}
