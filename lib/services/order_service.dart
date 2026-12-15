import '../models/order_model.dart';
import '../models/results.dart';
import '../models/ticket_model.dart';

abstract class OrderService {
  /// Étudiant connecté : commande atomique (débit, stock, commande, ticket).
  /// Lève `alreadyOrdered`, `menuUnavailable`, `outOfStock`,
  /// `insufficientBalance`, `network`, `timeout`…
  Future<OrderReceipt> commander(String menuId);

  /// Commandes de l'étudiant connecté, plus récentes d'abord.
  Stream<List<OrderModel>> historique();

  /// Liste administrative des commandes récentes (gérant uniquement).
  Stream<List<OrderModel>> commandesGestion({int limite = 100});

  /// Ticket en temps réel (passe à `used` quand l'agent valide).
  Stream<TicketModel?> ticket(String ticketId);
}
