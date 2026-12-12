import '../models/order_model.dart';
import '../models/ticket_model.dart';

/// Erreurs métier : le message est affiché tel quel à l'étudiant.
class CommandeException implements Exception {
  final String message;
  const CommandeException(this.message);
  @override
  String toString() => message;
}

class SoldeInsuffisantException extends CommandeException {
  const SoldeInsuffisantException()
    : super('Solde insuffisant. Demandez une recharge au gérant.');
}

class StockEpuiseException extends CommandeException {
  const StockEpuiseException() : super('Ce menu est épuisé.');
}

class CommandeResult {
  final OrderModel commande;
  final TicketModel ticket;
  final double nouveauSolde;
  const CommandeResult({
    required this.commande,
    required this.ticket,
    required this.nouveauSolde,
  });
}

enum TicketValidationStatus { valide, dejaUtilise, invalide }

class TicketValidationResult {
  final TicketValidationStatus status;
  final String message;
  const TicketValidationResult(this.status, this.message);
}

abstract class OrderService {
  /// Doit être atomique (transaction Firestore) :
  /// vérifie solde et stock, débite, décrémente, crée commande + ticket.
  Future<CommandeResult> commander({
    required String studentId,
    required String menuId,
  });

  Future<List<OrderModel>> historique(String studentId);
  Future<TicketModel?> ticketDe(String commandeId);
  Future<double> soldeDe(String studentId);
  Future<TicketValidationResult> validerTicket({
    required String qrToken,
    required String agentId,
  });
}
