import '../models/order_model.dart';
import '../models/ticket_model.dart';
import 'fake_menu_service.dart';
import 'order_service.dart';

class FakeOrderService implements OrderService {
  final FakeMenuService _menuService;
  final Map<String, double> _soldes = {'1': 5000};
  final Map<String, List<OrderModel>> _historique = {};
  final Map<String, TicketModel> _tickets = {};

  FakeOrderService(this._menuService);

  @override
  Future<CommandeResult> commander({
    required String studentId,
    required String menuId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final menu = _menuService.parId(menuId);
    if (menu == null) {
      throw const StockEpuiseException();
    }
    if (!menu.disponible) {
      throw const StockEpuiseException();
    }

    final solde = _soldes.putIfAbsent(studentId, () => 5000);
    if (solde < menu.prix) {
      throw const SoldeInsuffisantException();
    }

    final nouveauSolde = solde - menu.prix;
    _soldes[studentId] = nouveauSolde;
    _menuService.decrementerStock(menuId);

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final commande = OrderModel(
      id: 'commande-$timestamp',
      studentId: studentId,
      menuId: menuId,
      nomPlat: menu.nomPlat,
      service: menu.service,
      prix: menu.prix,
      date: DateTime.now(),
    );
    final ticket = TicketModel(
      id: 'ticket-$timestamp',
      commandeId: commande.id,
      studentId: studentId,
      qrToken: 'ABINCI:${commande.id}:$studentId',
    );

    _historique
        .putIfAbsent(studentId, () => <OrderModel>[])
        .insert(0, commande);
    _tickets[commande.id] = ticket;

    return CommandeResult(
      commande: commande,
      ticket: ticket,
      nouveauSolde: nouveauSolde,
    );
  }

  @override
  Future<List<OrderModel>> historique(String studentId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return List<OrderModel>.of(_historique[studentId] ?? const []);
  }

  @override
  Future<double> soldeDe(String studentId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return _soldes.putIfAbsent(studentId, () => 5000);
  }

  @override
  Future<TicketModel?> ticketDe(String commandeId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return _tickets[commandeId];
  }

  @override
  Future<TicketValidationResult> validerTicket({
    required String qrToken,
    required String agentId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (qrToken == 'ABINCI:DEMO:1') {
      final demoKey = 'demo-ticket';
      final existing = _tickets[demoKey];
      if (existing?.used == true) {
        return const TicketValidationResult(
          TicketValidationStatus.dejaUtilise,
          'Ce ticket a déjà été utilisé.',
        );
      }
      _tickets[demoKey] = TicketModel(
        id: 'ticket-demo',
        commandeId: demoKey,
        studentId: '1',
        qrToken: qrToken,
        used: true,
      );
      return const TicketValidationResult(
        TicketValidationStatus.valide,
        'Ticket valide. Repas marqué comme servi.',
      );
    }
    TicketModel? ticket;
    for (final item in _tickets.values) {
      if (item.qrToken == qrToken) {
        ticket = item;
        break;
      }
    }
    if (ticket == null) {
      return const TicketValidationResult(
        TicketValidationStatus.invalide,
        'Ticket invalide ou inconnu.',
      );
    }
    if (ticket.used) {
      return const TicketValidationResult(
        TicketValidationStatus.dejaUtilise,
        'Ce ticket a déjà été utilisé.',
      );
    }

    final validated = ticket.copyWith(used: true);
    _tickets[ticket.commandeId] = validated;
    return const TicketValidationResult(
      TicketValidationStatus.valide,
      'Ticket valide. Repas marqué comme servi.',
    );
  }
}
