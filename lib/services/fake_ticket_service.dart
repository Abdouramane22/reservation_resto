import '../core/errors/app_exception.dart';
import '../models/order_model.dart';
import '../models/results.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import 'business_rules.dart';
import 'fake_backend.dart';
import 'ticket_service.dart';

class FakeTicketService implements TicketService {
  FakeTicketService({required this.backend});

  final FakeBackend backend;

  UserModel _requireStaff() {
    final s = backend.session.value;
    if (s == null) throw AppException.unauthenticated();
    if (s.role != UserRole.agent && s.role != UserRole.manager) {
      throw AppException.permissionDenied();
    }
    return s;
  }

  TicketModel? _ticket(String token) {
    for (final t in backend.tickets.value) {
      if (t.id == token) return t;
    }
    return null;
  }

  OrderModel? _order(String id) {
    for (final o in backend.orders.value) {
      if (o.id == id) return o;
    }
    return null;
  }

  static const _unknown = TicketCheck(
    verdict: TicketVerdict.invalide,
    message: 'Ticket invalide : ce QR code n’est pas un ticket ABINCI.',
  );

  @override
  Future<TicketCheck> verifier(String qrPayload) async {
    _requireStaff();
    await backend.wait();
    final token = TicketModel.tokenFromPayload(qrPayload);
    if (token == null) return _unknown;
    final ticket = _ticket(token);
    return TicketRules.evaluate(
      ticket: ticket,
      order: ticket == null ? null : _order(ticket.commandeId),
    );
  }

  @override
  Future<TicketCheck> validerRetrait(String qrPayload) async {
    final staff = _requireStaff();
    await backend.wait();
    // --- section atomique (aucun await ci-dessous) ---
    final token = TicketModel.tokenFromPayload(qrPayload);
    if (token == null) return _unknown;
    final ticket = _ticket(token);
    final order = ticket == null ? null : _order(ticket.commandeId);
    final check = TicketRules.evaluate(ticket: ticket, order: order);
    if (check.verdict != TicketVerdict.valide) return check;

    final used = ticket!.copyWith(
      statut: TicketStatus.used,
      usedAt: backend.clock(),
      scannePar: staff.uid,
    );
    backend.tickets.value = [
      for (final t in backend.tickets.value)
        if (t.id == token) used else t,
    ];
    backend.orders.value = [
      for (final o in backend.orders.value)
        if (o.id == order!.id)
          o.copyWith(statut: OrderStatus.servie, servieLe: backend.clock())
        else
          o,
    ];
    return TicketCheck(
      verdict: TicketVerdict.servi,
      ticket: used,
      message: 'Retrait validé : le repas peut être remis.',
    );
  }

  @override
  Stream<List<TicketModel>> validationsRecentes({int limite = 30}) {
    final uid = backend.session.value?.uid;
    return backend.tickets.stream.map((all) {
      final list = all.where((t) => t.used && t.scannePar == uid).toList()
        ..sort(
          (a, b) =>
              (b.usedAt ?? DateTime(0)).compareTo(a.usedAt ?? DateTime(0)),
        );
      return list.take(limite).toList();
    });
  }
}
