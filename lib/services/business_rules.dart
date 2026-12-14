import '../core/errors/app_exception.dart';
import '../core/utils/date_keys.dart';
import '../models/menu_model.dart';
import '../models/order_model.dart';
import '../models/results.dart';
import '../models/ticket_model.dart';

/// Règles métier pures (sans Firebase) : partagées par les services Firestore,
/// les services fake et les tests.
abstract final class OrderRules {
  /// Identifiant déterministe : un étudiant ne peut commander qu'une fois un menu.
  static String orderId(String uid, String menuId) => '${uid}_$menuId';

  /// Vérifie qu'une commande est possible. L'ordre des contrôles est celui du
  /// cahier des charges : doublon, disponibilité, stock, solde.
  static void validate({
    required MenuModel menu,
    required int solde,
    required bool alreadyOrdered,
    DateTime? now,
  }) {
    if (alreadyOrdered) throw AppException.alreadyOrdered();
    final today = dayOnly(now ?? DateTime.now());
    if (!menu.actif || dayOnly(menu.date).isBefore(today)) {
      throw AppException.menuUnavailable();
    }
    if (menu.stockRestant <= 0) throw AppException.outOfStock();
    if (solde < menu.prix) throw AppException.insufficientBalance();
  }

  static int newBalance(int solde, int prix) => solde - prix;

  static bool canTransition(String from, String to) =>
      from == OrderStatus.commandee &&
      (to == OrderStatus.servie || to == OrderStatus.annulee);
}

abstract final class TicketRules {
  static bool canTransition(TicketStatus from, TicketStatus to) =>
      from == TicketStatus.active &&
      (to == TicketStatus.used ||
          to == TicketStatus.cancelled ||
          to == TicketStatus.expired);

  /// Évalue un ticket et sa commande. Aucun effet de bord.
  static TicketCheck evaluate({TicketModel? ticket, OrderModel? order}) {
    if (ticket == null) {
      return const TicketCheck(
        verdict: TicketVerdict.invalide,
        message: 'Ticket invalide : aucun ticket ne correspond à ce QR code.',
      );
    }
    if (order == null) {
      return TicketCheck(
        verdict: TicketVerdict.invalide,
        ticket: ticket,
        message: 'Commande introuvable pour ce ticket.',
      );
    }
    if (order.ticketId != ticket.id || order.studentId != ticket.studentId) {
      return TicketCheck(
        verdict: TicketVerdict.invalide,
        ticket: ticket,
        message: 'Ticket invalide : il ne correspond pas à la commande.',
      );
    }
    if (ticket.statut == TicketStatus.used ||
        order.statut == OrderStatus.servie) {
      return TicketCheck(
        verdict: TicketVerdict.dejaUtilise,
        ticket: ticket,
        message: 'Ticket déjà utilisé : le repas a déjà été retiré.',
      );
    }
    if (ticket.statut == TicketStatus.cancelled ||
        order.statut == OrderStatus.annulee) {
      return TicketCheck(
        verdict: TicketVerdict.annule,
        ticket: ticket,
        message: 'Ticket annulé : il ne donne plus droit à un repas.',
      );
    }
    if (ticket.statut == TicketStatus.expired) {
      return TicketCheck(
        verdict: TicketVerdict.invalide,
        ticket: ticket,
        message: 'Ticket expiré.',
      );
    }
    return TicketCheck(
      verdict: TicketVerdict.valide,
      ticket: ticket,
      message: 'Ticket valide.',
    );
  }
}

abstract final class WalletRules {
  static const maxRecharge = 100000;

  static void validateAmount(int montant) {
    if (montant < 1 || montant > maxRecharge) {
      throw AppException.invalidAmount();
    }
  }
}

abstract final class MenuRules {
  static const maxPrix = 100000;
  static const maxStock = 9999;

  static String menuId(String dateKey, String service) => '${dateKey}_$service';

  static void validateDraft(MenuDraft d) {
    final nom = d.nomPlat.trim();
    if (nom.isEmpty || nom.length > 80) {
      throw AppException.invalidInput(
        'Le nom du plat est obligatoire (80 caractères max).',
      );
    }
    if (d.description.length > 300) {
      throw AppException.invalidInput(
        'La description est trop longue (300 caractères max).',
      );
    }
    if (!MealService.values.contains(d.service)) {
      throw AppException.invalidInput(
        'Service invalide : choisissez midi ou soir.',
      );
    }
    if (d.prix < 1 || d.prix > maxPrix) {
      throw AppException.invalidInput(
        'Le prix doit être compris entre 1 et $maxPrix FCFA.',
      );
    }
    if (d.stock < 0 || d.stock > maxStock) {
      throw AppException.invalidInput(
        'Le stock doit être compris entre 0 et $maxStock.',
      );
    }
  }

  /// Nouveau stock restant quand le gérant modifie le stock initial :
  /// les repas déjà vendus restent vendus.
  static int stockAfterEdit({
    required int oldInitial,
    required int oldRestant,
    required int newInitial,
  }) {
    final restant = oldRestant + (newInitial - oldInitial);
    if (restant < 0) return 0;
    if (restant > newInitial) return newInitial;
    return restant;
  }
}
