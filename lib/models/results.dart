import 'order_model.dart';
import 'recharge_model.dart';
import 'ticket_model.dart';

class OrderReceipt {
  final OrderModel order;
  final TicketModel ticket;
  final int nouveauSolde;
  const OrderReceipt({
    required this.order,
    required this.ticket,
    required this.nouveauSolde,
  });
}

class RechargeResult {
  final RechargeModel recharge;
  final int nouveauSolde;
  const RechargeResult({required this.recharge, required this.nouveauSolde});
}

enum TicketVerdict { valide, servi, dejaUtilise, annule, invalide }

class TicketCheck {
  final TicketVerdict verdict;
  final TicketModel? ticket;
  final String message;
  const TicketCheck({
    required this.verdict,
    this.ticket,
    required this.message,
  });

  bool get ok =>
      verdict == TicketVerdict.valide || verdict == TicketVerdict.servi;
}

/// Données du formulaire de menu (gérant).
class MenuDraft {
  final DateTime date;
  final String service;
  final String nomPlat;
  final String description;
  final int prix;
  final int stock;
  final bool actif;

  const MenuDraft({
    required this.date,
    required this.service,
    required this.nomPlat,
    this.description = '',
    required this.prix,
    required this.stock,
    this.actif = true,
  });
}
